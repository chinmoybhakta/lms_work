import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:learn_relay/core/network/learning_api.dart';
import 'package:learn_relay/core/network/media_http_service.dart';
import 'package:learn_relay/core/network/rest_api.dart';
import 'package:learn_relay/core/services/local_storage_services/snapshot_store.dart';
import 'package:learn_relay/features/courses/data/course_repository.dart';
import 'package:learn_relay/features/lesson/data/lesson_repository.dart';
import 'package:learn_relay/features/notes/data/note_repository.dart';
import 'package:learn_relay/features/offline/data/media_native.dart';
import 'package:learn_relay/features/sync/data/sync_engine.dart';
import 'package:learn_relay/features/sync/data/sync_repository.dart';
import 'package:uuid/uuid.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../data/demo_snapshot.dart';
import '../data/learning_cache.dart';

class LearningController extends ChangeNotifier {
  final LearningApi api;
  final SnapshotStore store;
  final MediaFiles media;
  final bool monitor;
  LearningController({
    LearningApi? api,
    SnapshotStore? store,
    MediaFiles? media,
    MediaHttpService? mediaHttp,
    this.monitor = true,
  })  : api = api ?? RestApi(),
        store = store ?? DeviceStore(),
        media = media ?? MediaFiles(),
        _ownsApi = api == null {
    _courses = CourseRepository(this.api);
    _lessons = LessonRepository(this.api, mediaHttp: mediaHttp);
    _syncRemote = SyncRepository(this.api);
    _syncEngine = SyncEngine(_syncRemote);
  }
  final bool _ownsApi;
  final LearningCache _cache = LearningCache();
  late final CourseCatalog _catalog = CourseCatalog(_cache);
  late final ProgressProjection _progress =
      ProgressProjection(_cache, _catalog);
  late final NoteRepository _notes = NoteRepository(_cache, _catalog);
  late final CourseRepository _courses;
  late final LessonRepository _lessons;
  late final SyncRepository _syncRemote;
  late final SyncEngine _syncEngine;
  J? user;
  bool initialized = false,
      demo = false,
      online = true,
      syncing = false,
      forcedOffline = false,
      signing = false;
  String? error, storageError, requestId;
  bool sessionExpired = false;
  String? _key;
  String? get cursor => _cache.cursor;
  String? get lastLesson => _cache.lastLesson;
  set lastLesson(String? value) => _cache.lastLesson = value;
  String? get lastSync => _cache.lastSync;
  set lastSync(String? value) => _cache.lastSync = value;
  RecordIndex get records => _cache.records;
  List<J> get outbox => _cache.outbox;
  List<J> get blocked => _cache.blocked;
  Map<String, J> get downloads => _cache.downloads;
  final Map<String, double?> downloading = {};
  bool _disposed = false;
  bool _initializing = false;
  Timer? _timer, _debounce;
  StreamSubscription? _connection, _ws;
  DateTime _nextSync = DateTime.fromMillisecondsSinceEpoch(0);
  int _failures = 0, _epoch = 0;
  Future<void> _disk = Future.value();
  final _uuid = const Uuid();
  bool get signedIn => user != null;
  int get pending => outbox.length;
  String get name => s(user ?? {}, 'name', 'Student');
  String get account => _key ?? '';
  String? get lastSyncAt => lastSync;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  J get snapshot => _cache.snapshot(user);
  void _load(J snap) => _cache.load(snap);

  Future<void> _save() async {
    final key = _key;
    if (key == null) return;
    final frozen = obj(jsonDecode(jsonEncode(snapshot)));
    final operation =
        _disk.catchError((_) {}).then((_) => store.write(key, frozen));
    _disk = operation;
    try {
      await operation;
      storageError = null;
    } catch (_) {
      storageError =
          'Device storage is unavailable. Free some space and try again.';
      _notify();
      rethrow;
    }
  }

  Future<void> initialize() async {
    if (initialized || _initializing) return;
    _initializing = true;
    try {
      await api.restore();
      if (api.session != null) {
        user = obj(api.session!['user']);
        _key = s(user!, 'id');
        if (_key!.isEmpty) {
          user = null;
          _key = null;
        } else {
          _load(await store.read(_key!) ?? {});
          online = false;
        }
      } else {
        final snap = await store.read('demo');
        if (snap != null) {
          demo = true;
          _key = 'demo';
          user = {
            'id': 'demo',
            'name': 'Alex Morgan',
            'email': 'demo@learnrelay.local',
          };
          _load(snap);
        }
      }
    } catch (_) {
      error = 'Could not restore your saved session. Please sign in.';
    }
    initialized = true;
    _initializing = false;
    if (_disposed) return;
    _notify();
    if (monitor) {
      _connection = Connectivity().onConnectivityChanged.listen((states) {
        if (states.contains(ConnectivityResult.none)) {
          online = false;
          _notify();
        } else if (signedIn && !demo) {
          _nextSync = DateTime.fromMillisecondsSinceEpoch(0);
          unawaited(sync());
        }
      });
      _timer = Timer.periodic(const Duration(seconds: 25), (_) {
        if (signedIn && !demo) unawaited(sync());
      });
    }
    if (signedIn && !demo) unawaited(sync());
  }

  Future<void> login(String email, String password) async {
    await _authenticate(() => api.login(email, password));
  }

  Future<void> register(String name, String email, String password) async {
    await _authenticate(() => api.register(name, email, password));
  }

  Future<void> loginWithGoogle(String idToken) async {
    await _authenticate(() => api.loginWithGoogle(idToken));
  }

  Future<void> _authenticate(Future<J> Function() authenticate) async {
    if (signing) return;
    signing = true;
    error = null;
    _notify();
    try {
      final profile = await authenticate();
      _epoch++;
      sessionExpired = false;
      demo = false;
      forcedOffline = false;
      user = profile;
      _key = s(profile, 'id');
      _load(await store.read(_key!) ?? {});
      online = true;
      _nextSync = DateTime.fromMillisecondsSinceEpoch(0);
      _failures = 0;
      await _save();
      signing = false;
      _notify();
      unawaited(sync(manual: true));
    } catch (e) {
      error = e.toString();
      signing = false;
      _notify();
    }
  }

  Future<void> requestPasswordReset(String email) =>
      api.requestPasswordReset(email);

  Future<void> resetPassword(
          String email, String code, String newPassword) =>
      api.resetPassword(email, code, newPassword);

  Future<List<J>> sessions() => api.sessions();

  Future<void> startDemo() async {
    if (signing) return;
    _epoch++;
    demo = true;
    sessionExpired = false;
    forcedOffline = false;
    user = {
      'id': 'demo',
      'name': 'Alex Morgan',
      'email': 'demo@learnrelay.local',
    };
    _key = 'demo';
    error = null;
    online = true;
    _load(await store.read('demo') ?? demoSnapshot());
    await _save();
    _notify();
  }

  Future<void> logout() async {
    if (signing) return;
    signing = true;
    final key = _key;
    final wasDemo = demo;
    _epoch++;
    _debounce?.cancel();
    await _ws?.cancel();
    _ws = null;
    user = null;
    _key = null;
    demo = false;
    sessionExpired = false;
    forcedOffline = false;
    syncing = false;
    error = null;
    storageError = null;
    _load({});
    _notify();
    try {
      await _disk.catchError((_) {});
      if (key != null) {
        try {
          if (!wasDemo) await media.clear(key);
        } finally {
          await store.remove(key);
        }
      }
    } finally {
      try {
        if (!wasDemo) await api.logout();
      } finally {
        signing = false;
        _notify();
      }
    }
  }

  Future<void> logoutAll() async {
    if (signing) return;
    signing = true;
    _notify();
    try {
      await api.logoutAll();
      final key = _key;
      final wasDemo = demo;
      _epoch++;
      _debounce?.cancel();
      await _ws?.cancel();
      _ws = null;
      user = null;
      _key = null;
      demo = false;
      sessionExpired = false;
      forcedOffline = false;
      syncing = false;
      error = null;
      storageError = null;
      _load({});
      _notify();
      await _disk.catchError((_) {});
      if (key != null) {
        try {
          if (!wasDemo) await media.clear(key);
        } finally {
          await store.remove(key);
        }
      }
    } finally {
      signing = false;
      _notify();
    }
  }

  Future<void> reauthenticate(String password) async {
    final email = s(user ?? {}, "email");
    final profile = await api.login(email, password);
    if (s(profile, "id") != account) {
      await api.logout();
      throw const ApiError(401, "ACCOUNT_CHANGED",
          "Sign in using the original student account.");
    }
    user = profile;
    sessionExpired = false;
    online = true;
    error = null;
    await _ws?.cancel();
    _ws = null;
    _nextSync = DateTime.fromMillisecondsSinceEpoch(0);
    _notify();
    await sync(manual: true);
  }

  void onResume() {
    if (signedIn && !demo) unawaited(sync(manual: true));
  }

  void simulateOffline(bool value) {
    if (!demo) return;
    forcedOffline = value;
    online = !value;
    _notify();
    if (!value) unawaited(sync(manual: true));
  }

  // Feature-specific queries delegate to local projections. Controllers do
  // not duplicate database-derived state for individual screens.
  List<J> get courses => _catalog.courses;
  J course(String id) => _catalog.course(id);
  J lesson(String id) => _catalog.lesson(id);
  List<J> lessons(String id) => _catalog.lessons(id);
  bool enrolled(String id) => _catalog.enrolled(id);
  bool canAccess(J lesson) => _catalog.canAccess(lesson);
  List<J> get enrolledCourses => _catalog.enrolledCourses;
  J progress(String id) => _progress.progress(id);
  bool completed(String id) => _progress.completed(id);
  int get finishedCount => _progress.finishedCount;
  double fraction(String id) => _progress.fraction(id);
  J? get resumeLesson => _progress.resumeLesson;
  bool bookmarked(String id) => _catalog.bookmarked(id);
  List<J> get notes => _notes.notes;
  bool notePending(String id) => _notes.pending(id);

  bool readyOffline(J l) =>
      canAccess(l) &&
      (l['type'] == 'article' && l['content'] != null ||
          downloads.containsKey(s(l, 'id')));
  List<J> get offlineLessons => records['lesson']!
      .values
      .where((l) => enrolled(s(l, 'courseId')) && readyOffline(l))
      .toList();
  Future<void> openLesson(String id) async {
    lastLesson = id;
    await _save();
    _notify();
  }

  Future<void> _queue(String type, J data, {int? baseRev}) async {
    final m = {
      'mutationId': _uuid.v4(),
      'type': type,
      'data': data,
      if (baseRev != null) 'baseRev': baseRev,
      'localAt': DateTime.now().toUtc().toIso8601String(),
    };
    // Coalesce unsent progress only; never modify an ID that may have been transmitted.
    if (type == 'progress.upsert' && !syncing) {
      outbox.removeWhere(
        (o) =>
            o['type'] == type &&
            o['attempted'] != true &&
            o['data']['lessonId'] == data['lessonId'],
      );
    }
    outbox.add(m);
    await _save();
    _notify();
    _scheduleSync();
  }

  Future<void> saveProgress(
    String id,
    int seconds, {
    bool complete = false,
  }) async {
    if (!enrolled(s(lesson(id), 'courseId'))) return;
    final old = progress(id);
    final done = complete || old['status'] == 'completed';
    if (old['positionSeconds'] == seconds &&
        old.isNotEmpty &&
        (old['status'] == 'completed') == done) {
      return;
    }
    lastLesson = id;
    await _queue('progress.upsert', {
      'lessonId': id,
      'positionSeconds': seconds.clamp(0, 1000000),
      'completed': done,
      'clientUpdatedAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<void> toggleBookmark(String id) => _queue(
        bookmarked(id) ? 'bookmark.delete' : 'bookmark.upsert',
        {'courseId': id},
      );
  Future<void> saveNote(
    String lessonId,
    String body, {
    J? existing,
    int? at,
  }) async {
    if (body.trim().isEmpty || !enrolled(s(lesson(lessonId), 'courseId'))) {
      return;
    }
    final id = existing == null ? _uuid.v4() : s(existing, 'id');
    if (existing != null && notePending(id)) {
      throw const ApiError(
        0,
        'NOTE_PENDING',
        'Sync this note before editing it again. Your existing draft is safe.',
      );
    }
    await _queue(
      'note.upsert',
      {
        'id': id,
        'lessonId': lessonId,
        'body': body.trim(),
        'atSeconds': at,
      },
      baseRev: existing == null ? null : n(existing, 'rev'),
    );
  }

  Future<void> deleteNote(J note) async {
    final id = s(note, 'id');
    if (notePending(id)) {
      throw const ApiError(
        0,
        'NOTE_PENDING',
        'Sync this note before removing it.',
      );
    }
    await _queue('note.delete', {'id': id}, baseRev: n(note, 'rev'));
  }

  void _scheduleSync() {
    if (!online || forcedOffline) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), () {
      unawaited(sync());
    });
  }

  Future<void> enroll(String id) async {
    if (n(course(id), 'price') != 0) {
      throw const ApiError(
        402,
        'PAYMENT_REQUIRED',
        'This course requires checkout.',
      );
    }
    if (!online || forcedOffline) {
      throw const ApiError(0, 'OFFLINE', 'Connect to the internet to enroll.');
    }
    if (demo) {
      records['enrollment']!['enroll-$id'] = {
        'id': 'enroll-$id',
        'courseId': id,
      };
      await _save();
      _notify();
      return;
    }
    final r = await _courses.enroll(id);
    records['enrollment']![s(r, 'id')] = r;
    await _save();
    _notify();
    await sync(manual: true);
  }

  Future<String> checkout(String id) async {
    if (!online || demo) {
      throw const ApiError(
        0,
        'OFFLINE',
        'Checkout requires a live connection.',
      );
    }
    return _courses.checkout(id);
  }

  Future<J> playback(J l) async {
    if (!online || forcedOffline || demo) {
      throw const ApiError(
        0,
        'OFFLINE',
        'Connect to stream or use a downloaded lesson.',
      );
    }
    return _lessons.playback(s(l, 'id'));
  }

  Future<Uint8List> readPdf(J info) => _lessons.readPdf(info);

  Future<void> download(J l) async {
    final id = s(l, 'id'), key = account, epoch = _epoch;
    if (!canAccess(l)) {
      throw const ApiError(403, 'LOCKED', 'Enroll to access this lesson.');
    }
    if (l['type'] == 'article' && l['content'] != null) {
      downloads[id] = {
        'lessonId': id,
        'kind': 'article',
        'size': 0,
        'mediaId': null,
      };
      await _save();
      _notify();
      return;
    }
    if (kIsWeb) {
      throw const ApiError(
        0,
        'NATIVE_ONLY',
        'Download video, audio and PDFs on Android or iOS.',
      );
    }
    if (downloading.containsKey(id)) return;
    downloading[id] = null;
    _notify();
    try {
      final info = await playback(l);
      final path = await media.save(
        key,
        id,
        s(info, 'url'),
        s(info, 'mimeType'),
        n(info, 'sizeBytes'),
        (p) {
          if (epoch == _epoch) {
            downloading[id] = p;
            _notify();
          }
        },
      );
      if (epoch != _epoch) {
        await media.remove(path);
        return;
      }
      downloads[id] = {
        'lessonId': id,
        'kind': s(l, 'type'),
        'path': path,
        'size': n(info, 'sizeBytes'),
        'mediaId': l['mediaId'],
      };
      await _save();
    } finally {
      downloading.remove(id);
      _notify();
    }
  }

  Future<void> removeDownload(String id) async {
    final item = downloads[id];
    if (item == null) return;
    if (item['path'] != null) await media.remove(s(item, 'path'));
    downloads.remove(id);
    await _save();
    _notify();
  }

  Future<String?> localPath(String id) async {
    final d = downloads[id];
    if (d == null || d['path'] == null) return null;
    final p = s(d, 'path');
    if (await media.exists(p)) return p;
    downloads.remove(id);
    await _save();
    _notify();
    return null;
  }

  Future<void> sync({bool manual = false}) async {
    if (!signedIn ||
        syncing ||
        forcedOffline ||
        sessionExpired ||
        (!manual && DateTime.now().isBefore(_nextSync))) {
      return;
    }
    final epoch = _epoch;
    syncing = true;
    error = null;
    _notify();
    try {
      await _syncEngine.run(
          cache: _cache,
          persist: _save,
          isCurrent: () => epoch == _epoch && !_disposed,
          demo: demo);
      if (epoch != _epoch || _disposed) return;
      if (demo) {
        lastSync = DateTime.now().toUtc().toIso8601String();
        online = true;
        await _save();
        return;
      }
      for (final id in downloads.keys.toList()) {
        final l = lesson(id);
        final d = downloads[id]!;
        if (!canAccess(l) || l['mediaId'] != d['mediaId']) {
          await removeDownload(id);
        }
      }
      online = true;
      lastSync = DateTime.now().toUtc().toIso8601String();
      _failures = 0;
      _nextSync = DateTime.fromMillisecondsSinceEpoch(0);
      requestId = null;
      await _save();
      _ws ??= _syncRemote.changes()?.listen(
        (_) => _scheduleSync(),
        onDone: () {
          _ws = null;
        },
        onError: (_) {
          _ws = null;
        },
      );
    } on ApiError catch (e) {
      if (epoch != _epoch) return;
      error = e.message;
      requestId = e.requestId;
      if (e.transient) {
        online = false;
        _failures++;
        _nextSync = DateTime.now().add(
          Duration(seconds: e.retryAfter ?? (5 * (1 << _failures.clamp(0, 4)))),
        );
      }
      if (e.status == 401) {
        sessionExpired = true;
        error =
            'Session expired. Your local learning remains available; reconnect and sign in again.';
        online = false;
      }
    } catch (e) {
      if (epoch == _epoch) {
        error = storageError ??
            'Sync could not finish. Your pending changes will be retried.';
      }
    } finally {
      if (epoch == _epoch) {
        syncing = false;
        _notify();
        if (online && outbox.isNotEmpty && error == null) _scheduleSync();
      }
    }
  }

  Future<void> resolveBlocked(String id, {bool retry = false}) async {
    final m = blocked.where((m) => m['mutationId'] == id).firstOrNull;
    if (m == null) return;
    if (retry) {
      final copy = {...m, 'mutationId': _uuid.v4(), 'attempted': false}
        ..remove('failure')
        ..remove('result')
        ..remove('serverRecord');
      final server = obj(m['serverRecord']);
      if (s(m, 'type').startsWith('note.') && server['rev'] != null) {
        copy['baseRev'] = server['rev'];
      }
      outbox.add(copy);
    }
    blocked.remove(m);
    await _save();
    _notify();
    if (retry) _scheduleSync();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _debounce?.cancel();
    _ws?.cancel();
    _connection?.cancel();
    if (_ownsApi && api is RestApi) (api as RestApi).close();
    super.dispose();
  }
}

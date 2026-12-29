import 'dart:async';

import 'package:http/http.dart' as http;

import '../constant/api_endpoints.dart';
import '../services/local_storage_services/secure_storage_service.dart';
import 'learning_api.dart';
import 'http_service.dart';
import 'network_logger.dart';
import 'realtime_service.dart';

/// Authenticated API gateway. Only an explicit TOKEN_EXPIRED response may
/// trigger one replay; arbitrary timeouts and failed POSTs are not retried here.
class RestApi implements LearningApi {
  RestApi({
    http.Client? client,
    SessionVault? vault,
    NetworkLogger? logger,
    String baseUrl = ApiConfig.baseUrl,
    Duration timeout = ApiConfig.timeout,
  }) : _vault = vault ?? SecureVault(),
       _ownsLogger = logger == null {
    this.logger = logger ?? NetworkLogger();
    _http = HttpService(
      client: client ?? http.Client(),
      logger: this.logger,
      baseUrl: baseUrl,
      timeout: timeout,
    );
    _realtime = RealtimeService(baseUrl: baseUrl);
  }
  final SessionVault _vault;
  final bool _ownsLogger;
  late final NetworkLogger logger;
  late final HttpService _http;
  late final RealtimeService _realtime;
  J? _session;
  Future<void>? _refreshing;
  int? _refreshGeneration;
  int _generation = 0;
  // Serial storage mutations prevent a refresh from restoring a token after
  // logout or overwriting a newly authenticated user's credentials.
  Future<void> _vaultTail = Future.value();

  static const _changed = ApiError(401, 'SESSION_CHANGED', 'Sign in again.');
  static const _terminalCodes = {
    'SESSION_REVOKED',
    'TOKEN_INVALID',
    'TOKEN_MISSING',
    'REFRESH_TOKEN_INVALID',
    'REFRESH_TOKEN_REUSED',
  };
  @override
  J? get session => _session;
  @override
  Future<void> restore() async {
    final generation = _generation;
    final restored = await _vault.read();
    if (generation == _generation) _session = restored;
  }

  Future<void> _persist(int generation, J? value) {
    final work = _vaultTail.catchError((_) {}).then((_) async {
      if (generation != _generation) throw _changed;
      if (value == null) {
        await _vault.clear();
      } else {
        await _vault.write(value);
      }
      if (generation != _generation) throw _changed;
      _session = value;
    });
    _vaultTail = work;
    return work;
  }

  void _validate(J result, {bool withUser = false}) {
    if (s(result, 'accessToken').isEmpty ||
        s(result, 'refreshToken').isEmpty ||
        (withUser && s(obj(result['user']), 'id').isEmpty)) {
      throw const ApiError(
        502,
        'INVALID_SESSION_RESPONSE',
        'The server returned an incomplete session.',
      );
    }
  }

  @override
  Future<J> login(String email, String password) async {
    final generation = ++_generation;
    final result = await _http.request(
      'POST',
      ApiEndpoints.login,
      body: {'email': email, 'password': password, 'deviceName': 'LearnRelay'},
      phase: 'login',
    );
    return _acceptAuthResult(result, generation);
  }

  @override
  Future<J> register(String name, String email, String password) async {
    final generation = ++_generation;
    final result = await _http.request(
      'POST',
      ApiEndpoints.register,
      body: {
        'name': name,
        'email': email,
        'password': password,
        'deviceName': 'LearnRelay',
      },
      phase: 'register',
    );
    return _acceptAuthResult(result, generation);
  }

  @override
  Future<J> loginWithGoogle(String idToken) async {
    final generation = ++_generation;
    final result = await _http.request(
      'POST',
      ApiEndpoints.google,
      body: {'idToken': idToken, 'deviceName': 'LearnRelay'},
      phase: 'google-login',
    );
    return _acceptAuthResult(result, generation);
  }

  Future<J> _acceptAuthResult(dynamic raw, int generation) async {
    final result = obj(raw);
    if (generation != _generation) throw _changed;
    _validate(result, withUser: true);
    if (s(obj(result['user']), 'role') != 'student') {
      try {
        await _http.request(
          'POST',
          ApiEndpoints.logout,
          token: s(result, 'accessToken'),
          phase: 'logout',
        );
      } catch (_) {}
      throw const ApiError(
        403,
        'STUDENT_ONLY',
        'Please sign in with a student account.',
      );
    }
    await _persist(generation, result);
    return obj(result['user']);
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    await _http.request(
      'POST',
      ApiEndpoints.forgotPassword,
      body: {'email': email},
      phase: 'forgot-password',
    );
  }

  @override
  Future<void> resetPassword(
    String email,
    String code,
    String newPassword,
  ) async {
    await _http.request(
      'POST',
      ApiEndpoints.resetPassword,
      body: {'email': email, 'code': code, 'newPassword': newPassword},
      phase: 'reset-password',
    );
  }

  @override
  Future<void> logout() async {
    final token = s(_session ?? {}, 'accessToken');
    final generation = ++_generation;
    _session = null;
    logger.clear();
    await _persist(generation, null);
    if (token.isNotEmpty) {
      try {
        await _http.request(
          'POST',
          ApiEndpoints.logout,
          token: token,
          phase: 'logout',
        );
      } catch (_) {}
    }
  }

  @override
  Future<void> logoutAll() async {
    final session = _session;
    if (session == null) {
      throw const ApiError(401, 'SESSION_MISSING', 'Please sign in again.');
    }
    final generation = _generation;
    await call('POST', ApiEndpoints.logoutAll);
    if (generation != _generation) throw _changed;
    final nextGeneration = ++_generation;
    _session = null;
    await _persist(nextGeneration, null);
    logger.clear();
  }

  @override
  Future<List<J>> sessions() async {
    final result = await call('GET', ApiEndpoints.sessions);
    if (result is! List || result.any((item) => item is! Map)) {
      throw const ApiError(
        502,
        'INVALID_SESSIONS_RESPONSE',
        'The server returned an invalid sessions response.',
      );
    }
    return result
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<void> _invalidate(int generation) async {
    if (generation != _generation) return;
    final next = ++_generation;
    _session = null;
    await _persist(next, null);
  }

  Future<void> _refresh(String oldToken, int generation) async {
    if (generation != _generation) throw _changed;
    if (s(_session ?? {}, 'accessToken') != oldToken) return;
    if (_refreshing != null && _refreshGeneration == generation) {
      return _refreshing!;
    }
    final before = _session;
    final future = (() async {
      try {
        final tokens = obj(
          await _http.request(
            'POST',
            ApiEndpoints.refresh,
            body: {'refreshToken': s(before ?? {}, 'refreshToken')},
            phase: 'refresh',
          ),
        );
        if (generation != _generation) throw _changed;
        _validate(tokens);
        await _persist(generation, {...?before, ...tokens});
      } on ApiError catch (e) {
        if (e.status == 401) await _invalidate(generation);
        rethrow;
      }
    })();
    _refreshing = future;
    _refreshGeneration = generation;
    try {
      await future;
    } finally {
      if (identical(_refreshing, future)) {
        _refreshing = null;
        _refreshGeneration = null;
      }
    }
  }

  @override
  Future<dynamic> call(
    String method,
    String path, {
    J? body,
    Map<String, String>? query,
  }) async {
    if (_session == null) {
      throw const ApiError(401, 'SESSION_MISSING', 'Please sign in again.');
    }
    final generation = _generation,
        token = s(_session!, 'accessToken'),
        traceId = logger.nextId();
    Future<dynamic> send(String accessToken, int attempt) => _http.request(
      method,
      path,
      body: body,
      query: query,
      token: accessToken,
      traceId: traceId,
      attempt: attempt,
      phase: attempt == 1 ? 'request' : 'auth-replay',
    );
    try {
      final result = await send(token, 1);
      if (generation != _generation) throw _changed;
      return result;
    } on ApiError catch (e) {
      if (generation != _generation) throw _changed;
      if (e.status == 401 && e.code == 'TOKEN_EXPIRED') {
        await _refresh(token, generation);
        if (generation != _generation || _session == null) throw _changed;
        try {
          final result = await send(s(_session!, 'accessToken'), 2);
          if (generation != _generation) throw _changed;
          return result;
        } on ApiError catch (replayError) {
          if (replayError.status == 401) await _invalidate(generation);
          rethrow;
        }
      }
      if (e.status == 401 && _terminalCodes.contains(e.code)) {
        await _invalidate(generation);
      }
      rethrow;
    }
  }

  @override
  Stream<dynamic>? changes() =>
      _realtime.changes(s(_session ?? {}, 'accessToken'));
  void close() {
    _http.close();
    if (_ownsLogger) logger.dispose();
  }
}

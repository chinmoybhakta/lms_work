
import 'package:learn_relay/core/network/api_error.dart';
import 'package:learn_relay/core/utils/json.dart';
import 'package:learn_relay/features/learning/data/learning_cache.dart';

import 'sync_repository.dart';

/// Reconciles one durable cache with the server. Network acknowledgements are
/// applied only while the initiating account is still active.
class SyncEngine {
  const SyncEngine(this.remote);
  final SyncRepository remote;

  Future<void> run({
    required LearningCache cache,
    required Future<void> Function() persist,
    required bool Function() isCurrent,
    required bool demo,
  }) async {
    await persist();
    if (!isCurrent()) return;
    if (demo) {
      for (final m in [...cache.outbox]) {
        _demoApply(cache, m);
        cache.outbox.remove(m);
      }
      await persist();
      return;
    }
    if (cache.outbox.isNotEmpty) {
      final batch = cache.outbox.take(50).toList();
      for (final m in batch) {
        m['attempted'] = true;
      }
      await persist();
      if (!isCurrent()) return;
      final results = await remote.push(batch);
      if (!isCurrent()) return;
      for (final r in results) {
        final m = cache.outbox
            .where((m) => m['mutationId'] == r['mutationId'])
            .firstOrNull;
        if (m == null) continue;
        if (r['status'] == 'applied') {
          _applyResult(cache, m, r['record'] == null ? null : obj(r['record']));
        } else {
          cache.blocked.add({
            ...m,
            'failure': r['error'],
            'serverRecord': r['record'],
            'result': r['status']
          });
        }
        cache.outbox.remove(m);
      }
      await persist();
      if (!isCurrent()) return;
    }

    var pullCursor = cache.cursor;
    RecordIndex? rebuild;
    var restarted = false, more = true;
    while (more) {
      SyncPage page;
      try {
        page = await remote.pull(pullCursor);
      } on ApiError catch (e) {
        if (e.code == 'INVALID_CURSOR' && !restarted) {
          restarted = true;
          pullCursor = null;
          rebuild = emptyIndex();
          continue;
        }
        rethrow;
      }
      if (!isCurrent()) return;
      for (final change in page.changes) {
        cache.apply(s(change, 'entity'), s(change, 'id'),
            change['op'] == 'delete' ? null : obj(change['record']),
            target: rebuild);
      }
      pullCursor = page.cursor;
      more = page.hasMore;
      // New snapshot replaces the invalid-cursor catalog only when complete.
      if (rebuild == null) {
        cache.cursor = pullCursor;
        await persist();
      } else if (!more) {
        cache.records = rebuild;
        cache.cursor = pullCursor;
        await persist();
      }
      if (!isCurrent()) return;
    }
  }

  void _applyResult(LearningCache cache, J mutation, J? record) {
    final type = s(mutation, 'type'),
        data = obj(mutation['data']),
        entity = type.split('.').first;
    final entries = cache.records[entity];
    if (entries == null) return;
    if (type.endsWith('.delete')) {
      final ids = entries.entries
          .where((e) => entity == 'note'
              ? e.key == data['id']
              : e.value['courseId'] == data['courseId'])
          .map((e) => e.key)
          .toList();
      for (final id in ids) {
        entries.remove(id);
      }
    } else if (record != null && record.isNotEmpty) {
      // A server deduplication response can have a new progress row ID.
      // Keep exactly one canonical progress record for a lesson.
      if (entity == 'progress') {
        final ids = entries.entries
            .where((e) =>
                e.value['lessonId'] == record['lessonId'] &&
                e.key != record['id'])
            .map((e) => e.key)
            .toList();
        for (final id in ids) {
          entries.remove(id);
        }
      }
      cache.apply(entity, s(record, 'id'), record);
    }
  }

  void _demoApply(LearningCache cache, J m) {
    final type = s(m, 'type'),
        d = obj(m['data']),
        entity = type.split('.').first;
    if (type.endsWith('.delete')) {
      _applyResult(cache, m, null);
      return;
    }
    final id = type == 'progress.upsert'
        ? 'demo:${d['lessonId']}'
        : type == 'bookmark.upsert'
            ? 'demo:${d['courseId']}'
            : s(d, 'id');
    _applyResult(cache, m, {
      'id': id,
      ...d,
      'rev': 1,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
      if (entity == 'progress')
        'status': d['completed'] == true ? 'completed' : 'in_progress'
    });
  }
}

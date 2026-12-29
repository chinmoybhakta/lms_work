

import 'package:learn_relay/core/constant/api_endpoints.dart';
import 'package:learn_relay/core/network/learning_api.dart';

class SyncRepository {
  const SyncRepository(this.api);
  final LearningApi api;

  Future<List<J>> push(List<J> batch) async {
    final payload = batch
        .map((m) => {
              for (final k in ['mutationId', 'type', 'data', 'baseRev'])
                if (m.containsKey(k)) k: m[k]
            })
        .toList();
    final result = obj(await api
        .call('POST', ApiEndpoints.syncPush, body: {'mutations': payload}));
    if (result['results'] is! List) {
      throw const ApiError(502, 'INVALID_SYNC_RESPONSE',
          'The server returned an incomplete sync result.');
    }
    final results = rows(result['results']);
    // A result must be attributable to a queued mutation. Never silently drop
    // a local operation if its corresponding acknowledgement is absent.
    final expected = batch.map((m) => s(m, 'mutationId')).toSet();
    final actual = results.map((r) => s(r, 'mutationId')).toSet();
    if (expected.length != actual.length ||
        !expected.containsAll(actual) ||
        results.length != batch.length ||
        results.any((r) =>
            !['applied', 'conflict', 'rejected'].contains(r['status']))) {
      throw const ApiError(502, 'INVALID_SYNC_RESPONSE',
          'Some changes were not acknowledged. They are still safe locally.');
    }
    return results;
  }

  Future<SyncPage> pull(String? cursor) async {
    final data = obj(await api.call('GET', ApiEndpoints.syncPull,
        query: {'limit': '200', 'cursor': ?cursor}));
    if (data['cursor'] is! String ||
        data['changes'] is! List ||
        data['hasMore'] is! bool) {
      throw const ApiError(502, 'INVALID_SYNC_RESPONSE',
          'The server returned an unreadable sync page.');
    }
    final next = s(data, 'cursor');
    if (next.isEmpty || (data['hasMore'] == true && next == cursor)) {
      throw const ApiError(502, 'INVALID_SYNC_CURSOR',
          'The server did not advance the sync cursor.');
    }
    return SyncPage(rows(data['changes']), next, data['hasMore'] == true);
  }

  Stream<dynamic>? changes() => api.changes();
}

class SyncPage {
  const SyncPage(this.changes, this.cursor, this.hasMore);
  final List<J> changes;
  final String cursor;
  final bool hasMore;
}



import 'package:learn_relay/core/utils/json.dart';

typedef RecordIndex = Map<String, Map<String, J>>;

const entities = [
  'course',
  'lesson',
  'enrollment',
  'progress',
  'note',
  'bookmark'
];
RecordIndex emptyIndex() => {for (final entity in entities) entity: {}};

/// Single local source of truth for the durable learning data. The serialized
/// schema is unchanged from LearnRelay v1; existing cache rows remain readable.
class LearningCache {
  RecordIndex records = emptyIndex();
  List<J> outbox = [], blocked = [];
  Map<String, J> downloads = {};
  String? cursor, lastLesson, lastSync;

  Iterable<J> get overlay sync* {
    yield* blocked;
    yield* outbox;
  }

  void load(J snapshot) {
    records = {
      for (final e in entities)
        e: obj(obj(snapshot['records'])[e]).map((k, v) => MapEntry(k, obj(v)))
    };
    outbox = rows(snapshot['outbox']);
    blocked = rows(snapshot['blocked']);
    downloads = obj(snapshot['downloads']).map((k, v) => MapEntry(k, obj(v)));
    cursor = snapshot['cursor'] as String?;
    lastLesson = snapshot['lastLesson'] as String?;
    lastSync = snapshot['lastSync'] as String?;
  }

  J snapshot(J? user) => {
        'records': records,
        'outbox': outbox,
        'blocked': blocked,
        'downloads': downloads,
        'cursor': cursor,
        'lastLesson': lastLesson,
        'lastSync': lastSync,
        'user': user
      };

  void apply(String entity, String id, J? record, {RecordIndex? target}) {
    final index = target ?? records;
    if (!index.containsKey(entity) || id.isEmpty) return;
    if (record == null) {
      index[entity]!.remove(id);
    } else {
      index[entity]![id] = record;
    }
  }
}

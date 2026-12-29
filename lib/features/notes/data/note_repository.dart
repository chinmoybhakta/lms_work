

import 'package:learn_relay/core/utils/json.dart';
import 'package:learn_relay/features/courses/data/course_repository.dart';
import 'package:learn_relay/features/learning/data/learning_cache.dart';

class NoteRepository {
  const NoteRepository(this.cache, this.catalog);
  final LearningCache cache;
  final CourseCatalog catalog;

  List<J> get notes {
    final list = {...cache.records['note']!};
    for (final m in cache.overlay) {
      final d = obj(m['data']);
      if (m['type'] == 'note.upsert') {
        list[s(d, 'id')] = {
          ...?list[s(d, 'id')],
          ...d,
          'updatedAt': s(m, 'localAt')
        };
      } else if (m['type'] == 'note.delete') {
        list.remove(s(d, 'id'));
      }
    }
    return list.values
        .where((note) => catalog.canAccess(catalog.lesson(s(note, 'lessonId'))))
        .toList()
      ..sort((a, b) => s(b, 'updatedAt').compareTo(s(a, 'updatedAt')));
  }

  bool pending(String id) => cache.overlay.any(
      (m) => s(m, 'type').startsWith('note.') && s(obj(m['data']), 'id') == id);
}

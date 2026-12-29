import 'dart:typed_data';

import 'package:learn_relay/core/constant/api_endpoints.dart';
import 'package:learn_relay/core/network/learning_api.dart';
import 'package:learn_relay/core/network/media_http_service.dart';
import 'package:learn_relay/features/courses/data/course_repository.dart';
import 'package:learn_relay/features/learning/data/learning_cache.dart';


class LessonRepository {
  LessonRepository(this.api, {MediaHttpService? mediaHttp})
      : mediaHttp = mediaHttp ?? MediaHttpService();
  final MediaHttpService mediaHttp;
  final LearningApi api;
  Future<Uint8List> readPdf(J info) =>
      mediaHttp.readPdf(s(info, 'url'), expectedBytes: n(info, 'sizeBytes'));
  Future<J> playback(String id) async =>
      obj(await api.call('GET', ApiEndpoints.playback(id)));
}

/// Progress always includes pending local writes, so opening a lesson does
/// not depend on whether the last server sync completed.
class ProgressProjection {
  const ProgressProjection(this.cache, this.catalog);
  final LearningCache cache;
  final CourseCatalog catalog;

  J progress(String id) {
    J value = cache.records['progress']!.values
            .where((p) => s(p, 'lessonId') == id)
            .firstOrNull ??
        {};
    for (final m in cache.overlay.where((m) =>
        m['type'] == 'progress.upsert' && obj(m['data'])['lessonId'] == id)) {
      final d = obj(m['data']);
      value = {
        ...value,
        'lessonId': id,
        'positionSeconds': d['positionSeconds'],
        'status': d['completed'] == true || value['status'] == 'completed'
            ? 'completed'
            : 'in_progress',
        'clientUpdatedAt': d['clientUpdatedAt']
      };
    }
    return value;
  }

  bool completed(String id) => progress(id)['status'] == 'completed';
  int get finishedCount => cache.records['lesson']!.values
      .where((l) => catalog.enrolled(s(l, 'courseId')) && completed(s(l, 'id')))
      .length;
  double fraction(String courseId) {
    final list = catalog.lessons(courseId);
    return list.isEmpty
        ? 0
        : list.where((l) => completed(s(l, 'id'))).length / list.length;
  }

  J? get resumeLesson {
    final last = catalog.lesson(cache.lastLesson ?? '');
    if (catalog.canAccess(last) &&
        catalog.enrolled(s(last, 'courseId')) &&
        !completed(s(last, 'id'))) {
      return last;
    }
    final candidates = cache.records['lesson']!.values
        .where((l) =>
            catalog.enrolled(s(l, 'courseId')) &&
            !completed(s(l, 'id')) &&
            catalog.canAccess(l))
        .toList();
    candidates.sort((a, b) => s(progress(s(b, 'id')), 'clientUpdatedAt')
        .compareTo(s(progress(s(a, 'id')), 'clientUpdatedAt')));
    return candidates.firstOrNull;
  }
}

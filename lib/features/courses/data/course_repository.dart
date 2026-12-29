import 'package:learn_relay/core/constant/api_endpoints.dart';
import 'package:learn_relay/core/network/learning_api.dart';
import 'package:learn_relay/features/learning/data/learning_cache.dart';

/// Network calls for the courses feature. All authentication and response
/// decoding are handled by the injected API gateway.
class CourseRepository {
  const CourseRepository(this.api);
  final LearningApi api;
  Future<J> enroll(String id) async =>
      obj(await api.call('POST', ApiEndpoints.enroll(id)));
  Future<String> checkout(String id) async {
    final data = obj(await api.call('POST', ApiEndpoints.checkout(id)));
    final url = s(data, 'paymentUrl');
    if (url.isEmpty) {
      throw const ApiError(
          502, 'INVALID_CHECKOUT', 'The payment page was not returned.');
    }
    return url;
  }
}

/// Local-only projection of synced courses, lessons and enrollment.
class CourseCatalog {
  const CourseCatalog(this.cache);
  final LearningCache cache;
  List<J> get courses => cache.records['course']!.values
      .where((c) => s(c, 'status', 'published') == 'published')
      .toList()
    ..sort((a, b) => s(a, 'title').compareTo(s(b, 'title')));
  J course(String id) => cache.records['course']![id] ?? {};
  J lesson(String id) => cache.records['lesson']![id] ?? {};
  List<J> lessons(String id) => cache.records['lesson']!.values
      .where((l) => s(l, 'courseId') == id)
      .toList()
    ..sort((a, b) => n(a, 'position').compareTo(n(b, 'position')));
  bool enrolled(String id) =>
      cache.records['enrollment']!.values.any((e) => s(e, 'courseId') == id);
  bool canAccess(J l) =>
      l.isNotEmpty && (enrolled(s(l, 'courseId')) || l['isPreview'] == true);
  List<J> get enrolledCourses =>
      courses.where((c) => enrolled(s(c, 'id'))).toList();
  bool bookmarked(String id) {
    var value =
        cache.records['bookmark']!.values.any((b) => s(b, 'courseId') == id);
    for (final mutation
        in cache.overlay.where((m) => s(obj(m['data']), 'courseId') == id)) {
      if (mutation['type'] == 'bookmark.upsert') value = true;
      if (mutation['type'] == 'bookmark.delete') value = false;
    }
    return value;
  }
}

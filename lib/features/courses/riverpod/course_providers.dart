import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:learn_relay/core/utils/json.dart';
import 'package:learn_relay/features/learning/riverpod/learning_provider.dart';

enum CourseFilter { enrolled, explore, saved }

final courseFilterProvider =
    StateProvider.autoDispose<CourseFilter>((ref) => CourseFilter.enrolled);
final courseSearchProvider = StateProvider.autoDispose<String>((ref) => '');

final visibleCoursesProvider = Provider.autoDispose<List<J>>((ref) {
  final vm = ref.watch(learningControllerProvider);
  final filter = ref.watch(courseFilterProvider);
  final query = ref.watch(courseSearchProvider).trim().toLowerCase();
  return vm.courses.where((course) {
    final id = s(course, 'id');
    final included = switch (filter) {
      CourseFilter.enrolled => vm.enrolled(id),
      CourseFilter.saved => vm.bookmarked(id),
      CourseFilter.explore => true,
    };
    return included &&
        '${s(course, 'title')} ${s(course, 'category')} ${s(course, 'instructorName')}'
            .toLowerCase()
            .contains(query);
  }).toList();
});

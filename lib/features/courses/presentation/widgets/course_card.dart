import 'package:go_router/go_router.dart';
import 'package:learn_relay/core/routes/route_name.dart';
import 'package:learn_relay/core/theme/theme.dart';
import 'package:learn_relay/core/utils/common_widget/common_widgets.dart';
import 'package:learn_relay/core/utils/json.dart';
import 'package:learn_relay/features/learning/riverpod/learning_controller.dart';
import 'package:material_ui/material_ui.dart';

import 'course_art.dart';

class CourseCard extends StatelessWidget {
  final LearningController vm;
  final J course;
  const CourseCard(this.vm, this.course, {super.key});
  @override
  Widget build(BuildContext context) {
    final id = s(course, 'id'), enrolled = vm.enrolled(s(course, 'id'));
    final fraction = vm.fraction(id);
    return Panel(
      padding: const EdgeInsets.all(13),
      onTap: () =>
          context.pushNamed(RouteName.course, pathParameters: {'courseId': id}),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CourseArt(course, live: vm.online && !vm.demo),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s(course, 'category'),
                  style: const TextStyle(
                    fontSize: 11,
                    color: muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  s(course, 'title'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                if (enrolled) ...[
                  Row(
                    children: [
                      Expanded(child: ProgressLine(fraction)),
                      const SizedBox(width: 8),
                      Text(
                        '${(fraction * 100).round()}%',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: green,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${vm.lessons(id).where((l) => vm.completed(s(l, 'id'))).length} of ${n(course, 'lessonCount')} lessons',
                    style: const TextStyle(fontSize: 11, color: muted),
                  ),
                ] else
                  Text(
                    '${n(course, 'lessonCount')} lessons • ${n(course, 'price') == 0 ? 'Free' : 'Paid course'}',
                    style: const TextStyle(fontSize: 12, color: muted),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: vm.bookmarked(id) ? 'Remove bookmark' : 'Bookmark course',
            onPressed: () => report(context, () => vm.toggleBookmark(id)),
            icon: Icon(
              vm.bookmarked(id)
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              color: green,
            ),
          ),
        ],
      ),
    );
  }
}

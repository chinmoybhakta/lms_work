

import 'package:learn_relay/core/network/api_error.dart';
import 'package:learn_relay/core/theme/theme.dart';
import 'package:learn_relay/core/utils/common_widget/common_widgets.dart';
import 'package:learn_relay/core/utils/json.dart';
import 'package:learn_relay/features/courses/presentation/widgets/course_art.dart';
import 'package:learn_relay/features/learning/riverpod/learning_controller.dart';
import 'package:learn_relay/features/lesson/presentation/lesson_navigation.dart';
import 'package:learn_relay/features/lesson/presentation/widgets/lesson_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class CourseDetail extends StatelessWidget {
  final LearningController vm;
  final J original;
  const CourseDetail(this.vm, this.original, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          final id = s(original, 'id'), c = vm.course(s(original, 'id'));
          final course = c.isEmpty ? original : c, enrolled = vm.enrolled(id);
          final lessons = vm.lessons(id);
          final next = lessons
              .where((l) => vm.canAccess(l) && !vm.completed(s(l, 'id')))
              .firstOrNull;
          return Scaffold(
            appBar: AppBar(
              title: const Text('Course details'),
              actions: [
                IconButton(
                  tooltip: 'Bookmark course',
                  onPressed: () => report(context, () => vm.toggleBookmark(id)),
                  icon: Icon(
                    vm.bookmarked(id) ? Icons.bookmark : Icons.bookmark_outline,
                    color: green,
                  ),
                ),
              ],
            ),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Panel(
                        color: ink,
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CourseArt(
                                  course,
                                  size: 80,
                                  live: vm.online && !vm.demo,
                                ),
                                const SizedBox(width: 15),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s(course, 'category'),
                                        style: const TextStyle(
                                          color: Color(0xFFD7EF92),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        s(course, 'title'),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 25,
                                          height: 1.16,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 15),
                            Text(
                              'By ${s(course, 'instructorName', 'Instructor')} • ${s(course, 'level', 'beginner')}',
                              style: const TextStyle(color: Color(0xFFD1E3D8)),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              s(course, 'description'),
                              style: const TextStyle(
                                color: Colors.white70,
                                height: 1.5,
                              ),
                            ),
                            if (enrolled) ...[
                              const SizedBox(height: 17),
                              Text(
                                '${(vm.fraction(id) * 100).round()}% complete',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ProgressLine(
                                vm.fraction(id),
                                color: const Color(0xFFD7EF92),
                                background: const Color(0xFF315649),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 15),
                      if (enrolled && next != null)
                        FilledButton.icon(
                          onPressed: () => openLesson(context, vm, next),
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Continue course'),
                        )
                      else if (!enrolled)
                        FilledButton.icon(
                          onPressed: () => report(
                            context,
                            () async {
                              if (n(course, 'price') == 0) {
                                await vm.enroll(id);
                              } else {
                                final url = await vm.checkout(id);
                                final uri = Uri.tryParse(url);
                                if (uri == null ||
                                    !['https', 'http'].contains(uri.scheme) ||
                                    !await launchUrl(
                                      uri,
                                      mode: LaunchMode.externalApplication,
                                    )) {
                                  throw const ApiError(
                                    0,
                                    'PAYMENT',
                                    'Could not open checkout.',
                                  );
                                }
                              }
                            },
                            success: n(course, 'price') == 0
                                ? 'Course added to My courses'
                                : null,
                          ),
                          icon: Icon(
                            n(course, 'price') == 0
                                ? Icons.add_circle_outline
                                : Icons.shopping_bag_outlined,
                          ),
                          label: Text(
                            n(course, 'price') == 0
                                ? 'Enroll for free'
                                : 'Open secure checkout',
                          ),
                        ),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Course lessons',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          Tag('${lessons.length} lessons',
                              icon: Icons.menu_book),
                        ],
                      ),
                      const SizedBox(height: 11),
                      if (lessons.isEmpty)
                        Empty(
                          Icons.cloud_off_outlined,
                          'Lessons not available',
                          'Reconnect and sync to load course materials.',
                          action: OutlinedButton(
                            onPressed: () => vm.sync(manual: true),
                            child: const Text('Retry sync'),
                          ),
                        )
                      else
                        ...lessons.map(
                          (l) => Padding(
                            padding: const EdgeInsets.only(bottom: 9),
                            child: LessonTile(vm, l),
                          ),
                        ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
}

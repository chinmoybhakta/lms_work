
import 'package:learn_relay/core/theme/theme.dart';
import 'package:learn_relay/core/utils/common_widget/common_widgets.dart';
import 'package:learn_relay/core/utils/json.dart';
import 'package:learn_relay/features/courses/presentation/widgets/course_card.dart';
import 'package:learn_relay/features/learning/riverpod/learning_controller.dart';
import 'package:material_ui/material_ui.dart';

import 'widgets/metric.dart';
import 'widgets/resume_card.dart';

class Dashboard extends StatelessWidget {
  final LearningController vm;
  final ValueChanged<int> tab;
  const Dashboard(this.vm, this.tab, {super.key});
  @override
  Widget build(BuildContext context) {
    final resume = vm.resumeLesson;
    final course =
        resume == null ? <String, dynamic>{} : vm.course(s(resume, 'courseId'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Good to see you,',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: muted),
                  ),
                  Text(
                    '${vm.name.split(' ').first}.',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 5),
            const CircleAvatar(
              radius: 28,
              backgroundColor: mint,
              child: Icon(Icons.wb_sunny_outlined, color: green, size: 30),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (vm.enrolledCourses.isEmpty)
          Empty(
            Icons.school_outlined,
            'Your learning starts here',
            'Explore courses and enroll in the topics you want to study.',
            action: FilledButton(
              onPressed: () => tab(1),
              child: const Text('Find a course'),
            ),
          )
        else if (resume != null)
          ResumeCard(vm, resume, course)
        else
          Empty(
            Icons.emoji_events_outlined,
            'You’re all caught up!',
            'Every available lesson is completed. Explore your courses or discover a new topic.',
            action: FilledButton(
              onPressed: () => tab(1),
              child: const Text('Explore courses'),
            ),
          ),
        const SizedBox(height: 20),
        Text(
          'Your learning at a glance',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Metric(
                Icons.menu_book_rounded,
                '${vm.enrolledCourses.length}',
                'Courses',
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Metric(
                Icons.check_circle_outline,
                '${vm.finishedCount}',
                'Completed',
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Metric(
                Icons.downloading_rounded,
                '${vm.offlineLessons.length}',
                'Offline ready',
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Panel(
          color: const Color(0xFFEDF1D9),
          padding: const EdgeInsets.all(15),
          onTap: () => tab(2),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.cloud_done_outlined,
                  color: green,
                  size: 27,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Study without a signal',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: ink,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Open saved lessons and pick up from the same place.',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: green,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('My courses', style: Theme.of(context).textTheme.titleLarge),
            TextButton(onPressed: () => tab(1), child: const Text('View all')),
          ],
        ),
        const SizedBox(height: 3),
        if (vm.enrolledCourses.isEmpty)
          const Text(
            'Your enrolled courses will appear here.',
            style: TextStyle(color: muted),
          )
        else
          ...vm.enrolledCourses.take(4).map(
                (c) => Padding(
                  padding: const EdgeInsets.only(bottom: 11),
                  child: CourseCard(vm, c),
                ),
              ),
        const SizedBox(height: 10),
      ],
    );
  }
}

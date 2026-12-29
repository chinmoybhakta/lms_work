
import 'package:learn_relay/core/theme/theme.dart';
import 'package:learn_relay/core/utils/common_widget/common_widgets.dart';
import 'package:learn_relay/features/learning/riverpod/learning_controller.dart';
import 'package:material_ui/material_ui.dart';

import 'widgets/course_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../riverpod/course_providers.dart';

class CoursesPage extends ConsumerStatefulWidget {
  final LearningController vm;
  const CoursesPage(this.vm, {super.key});
  @override
  ConsumerState<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends ConsumerState<CoursesPage> {
  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final filter = ref.watch(courseFilterProvider);
    final query = ref.watch(courseSearchProvider);
    final list = ref.watch(visibleCoursesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('My learning', style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: 6),
        const Text(
          'Find the right lesson, faster.',
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 20),
        TextField(
          onChanged: (v) => ref.read(courseSearchProvider.notifier).state = v,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded, color: green),
            hintText: 'Search course or topic',
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          children: [
            for (final item in ['Enrolled', 'Explore', 'Saved'].asMap().entries)
              ChoiceChip(
                label: Text(item.value),
                selected: filter.index == item.key,
                onSelected: (_) => ref
                    .read(courseFilterProvider.notifier)
                    .state = CourseFilter.values[item.key],
                selectedColor: mint,
                showCheckmark: false,
              ),
          ],
        ),
        const SizedBox(height: 15),
        Text(
          '${list.length} ${list.length == 1 ? 'course' : 'courses'}',
          style: const TextStyle(
            color: muted,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        if (list.isEmpty)
          Empty(
            Icons.search_off_rounded,
            'No courses found',
            query.isNotEmpty
                ? 'Try a different search.'
                : filter == CourseFilter.enrolled
                    ? 'Explore a course to start learning.'
                    : filter == CourseFilter.saved
                        ? 'Bookmark a course to save it for later.'
                        : 'Connect and sync to update the catalog.',
            action: filter == CourseFilter.enrolled
                ? FilledButton(
                    onPressed: () => ref
                        .read(courseFilterProvider.notifier)
                        .state = CourseFilter.explore,
                    child: const Text('Explore courses'),
                  )
                : null,
          )
        else
          ...list.map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: CourseCard(vm, c),
            ),
          ),
      ],
    );
  }
}

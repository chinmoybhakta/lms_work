

import 'package:learn_relay/core/theme/theme.dart';
import 'package:learn_relay/core/utils/common_widget/common_widgets.dart';
import 'package:learn_relay/core/utils/json.dart';
import 'package:learn_relay/features/learning/riverpod/learning_controller.dart';
import 'package:learn_relay/features/lesson/presentation/lesson_navigation.dart';
import 'package:material_ui/material_ui.dart';

class ResumeCard extends StatelessWidget {
  final LearningController vm;
  final J lesson, course;
  const ResumeCard(this.vm, this.lesson, this.course, {super.key});
  @override
  Widget build(BuildContext context) {
    final percent = (vm.fraction(s(course, 'id')) * 100).round();
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: ink,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -31,
            top: -40,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF315649), width: 27),
              ),
            ),
          ),
          Positioned(
            right: 15,
            top: 22,
            child: Transform.rotate(
              angle: .12,
              child: Container(
                width: 65,
                height: 65,
                decoration: BoxDecoration(
                  color: const Color(0xFF326856),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.auto_stories_rounded,
                  size: 37,
                  color: Color(0xFFDEF3D4),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(21),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.play_circle_fill_rounded,
                      size: 17,
                      color: Color(0xFFDBEFA6),
                    ),
                    SizedBox(width: 6),
                    Text(
                      'CONTINUE LEARNING',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                        color: Color(0xFFDBEFA6),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                Padding(
                  padding: const EdgeInsets.only(right: 66),
                  child: Text(
                    s(course, 'title'),
                    style: const TextStyle(
                      fontSize: 26,
                      height: 1.14,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: -.7,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Lesson ${n(lesson, 'position')}  •  ${s(lesson, 'title')}',
                  style: const TextStyle(
                    color: Color(0xFFD1E3D8),
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Course progress',
                      style: TextStyle(color: Color(0xFFD1E3D8), fontSize: 12),
                    ),
                    Text(
                      '$percent%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                ProgressLine(
                  percent / 100,
                  color: const Color(0xFFD7EF92),
                  background: const Color(0xFF315649),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFD7EF92),
                      foregroundColor: ink,
                    ),
                    onPressed: () => openLesson(context, vm, lesson),
                    icon: const Icon(Icons.play_arrow_rounded, size: 24),
                    label: const Text('Resume lesson'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

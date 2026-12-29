import 'package:learn_relay/core/theme/theme.dart';
import 'package:learn_relay/core/utils/common_widget/common_widgets.dart';
import 'package:learn_relay/core/utils/json.dart';
import 'package:learn_relay/features/learning/riverpod/learning_controller.dart';
import 'package:material_ui/material_ui.dart';

import '../lesson_format.dart';
import '../lesson_navigation.dart';

class LessonTile extends StatelessWidget {
  final LearningController vm;
  final J lesson;
  final bool offline;
  const LessonTile(this.vm, this.lesson, {super.key, this.offline = false});
  @override
  Widget build(BuildContext context) {
    final id = s(lesson, 'id'),
        locked = !vm.canAccess(lesson),
        ready = vm.readyOffline(lesson),
        done = vm.completed(id),
        busy = vm.downloading.containsKey(id);
    final p = vm.progress(id);
    return Panel(
      padding: const EdgeInsets.all(12),
      onTap: locked ? null : () => openLesson(context, vm, lesson),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: locked ? cream : mint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              locked
                  ? Icons.lock_outline
                  : done
                      ? Icons.check_circle_rounded
                      : lessonIcon(lesson),
              color: locked ? muted : green,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s(lesson, 'title'),
                  style: const TextStyle(
                    color: ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${lessonLabel(lesson)}${n(lesson, 'durationSeconds') > 0 ? ' • ${timeLabel(n(lesson, 'durationSeconds'))}' : ''}${done ? ' • Completed' : n(p, 'positionSeconds') > 0 ? ' • Resume ${timeLabel(n(p, 'positionSeconds'))}' : ''}',
                  style: const TextStyle(fontSize: 12, color: muted),
                ),
                if (ready && !locked)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Available offline',
                      style: TextStyle(
                        color: green,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ),
                if (busy)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: LinearProgressIndicator(value: vm.downloading[id]),
                  ),
              ],
            ),
          ),
          if (!locked && vm.enrolled(s(lesson, 'courseId')) && !busy)
            IconButton(
              tooltip: vm.downloads.containsKey(id)
                  ? 'Remove download'
                  : ready
                      ? 'Article cached'
                      : 'Download lesson',
              onPressed: vm.downloads.containsKey(id)
                  ? () => report(
                        context,
                        () => vm.removeDownload(id),
                        success: 'Download removed',
                      )
                  : ready
                      ? null
                      : () => report(
                            context,
                            () => vm.download(lesson),
                            success: 'Lesson saved offline',
                          ),
              icon: Icon(
                vm.downloads.containsKey(id)
                    ? Icons.download_done_rounded
                    : ready
                        ? Icons.check_circle_outline
                        : Icons.file_download_outlined,
                color: green,
              ),
            )
          else if (!locked && !busy)
            const Icon(Icons.chevron_right, color: green),
        ],
      ),
    );
  }
}

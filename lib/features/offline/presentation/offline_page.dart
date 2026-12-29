

import 'package:learn_relay/core/theme/theme.dart';
import 'package:learn_relay/core/utils/common_widget/common_widgets.dart';
import 'package:learn_relay/core/utils/json.dart';
import 'package:learn_relay/features/learning/riverpod/learning_controller.dart';
import 'package:learn_relay/features/lesson/presentation/widgets/lesson_tile.dart';
import 'package:material_ui/material_ui.dart';

class OfflinePage extends StatelessWidget {
  final LearningController vm;
  final ValueChanged<int> tab;
  const OfflinePage(this.vm, this.tab, {super.key});
  @override
  Widget build(BuildContext context) {
    final items = vm.offlineLessons;
    final size = vm.downloads.values.fold<int>(0, (a, b) => a + n(b, 'size'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Offline library',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 7),
        const Text(
          'Learning that travels with you.',
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 20),
        Panel(
          color: ink,
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFF326856),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.download_for_offline_outlined,
                  color: Color(0xFFD7EF92),
                  size: 36,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${items.length} lessons ready',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${(size / 1024 / 1024).toStringAsFixed(1)} MB media on device',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'Cached articles work without extra downloads.',
                      style: TextStyle(color: Color(0xFFD1E3D8), fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Panel(
          color: mint,
          padding: const EdgeInsets.all(14),
          child: const Row(
            children: [
              Icon(Icons.info_outline, color: green),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Download course videos, audio and PDFs when you have a reliable connection. Progress and notes queue automatically.',
                  style: TextStyle(color: green, fontSize: 12, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Available without internet',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          Empty(
            Icons.save_alt_rounded,
            'Nothing saved yet',
            'Open one of your courses and save a lesson for offline study.',
            action: FilledButton(
              onPressed: () => tab(1),
              child: const Text('Go to my courses'),
            ),
          )
        else
          ...items.map(
            (l) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 5),
                    child: Text(
                      s(vm.course(s(l, 'courseId')), 'title'),
                      style: const TextStyle(
                        fontSize: 11,
                        color: muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  LessonTile(vm, l, offline: true),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

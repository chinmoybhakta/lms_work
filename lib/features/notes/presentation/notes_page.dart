
import 'package:flutter/foundation.dart';
import 'package:learn_relay/core/theme/theme.dart';
import 'package:learn_relay/core/utils/common_widget/common_widgets.dart';
import 'package:learn_relay/core/utils/json.dart';
import 'package:learn_relay/features/learning/riverpod/learning_controller.dart';
import 'package:learn_relay/features/lesson/presentation/lesson_format.dart';
import 'package:learn_relay/features/lesson/presentation/lesson_navigation.dart';
import 'package:material_ui/material_ui.dart';

import 'widgets/note_dialog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../riverpod/note_providers.dart';

class NotesPage extends ConsumerStatefulWidget {
  final LearningController vm;
  final ValueChanged<int> tab;
  const NotesPage(this.vm, this.tab, {super.key});
  @override
  ConsumerState<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends ConsumerState<NotesPage> {
  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final query = ref.watch(noteSearchProvider);
    final notes = ref.watch(visibleNotesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Study notes', style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: 7),
        const Text(
          'Keep what matters. Revisit it anytime.',
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 20),
        TextField(
          onChanged: (v) => ref.read(noteSearchProvider.notifier).state = v,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search, color: green),
            hintText: 'Search your notes',
          ),
        ),
        const SizedBox(height: 15),
        if (notes.isEmpty)
          Empty(
            Icons.edit_note_rounded,
            query.isEmpty ? 'Your notebook is empty' : 'No matching notes',
            query.isEmpty
                ? 'Open a lesson and create a note. It stays available even when you’re offline.'
                : 'Try searching for another word.',
            action: query.isEmpty
                ? FilledButton(
                    onPressed: () => widget.tab(1),
                    child: const Text('Open a course'),
                  )
                : null,
          )
        else
          ...notes.map((note) {
            final l = vm.lesson(s(note, 'lessonId'));
            final pending = vm.notePending(s(note, 'id'));
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s(l, 'title', 'Lesson'),
                            style: const TextStyle(
                              color: green,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (pending)
                          const Tag(
                            'Pending',
                            icon: Icons.cloud_upload_outlined,
                          ),
                        PopupMenuButton<String>(
                          tooltip: 'Note actions',
                          onSelected: (value) async {
                            if (value == 'edit') {
                              await noteDialog(context, vm, l, note: note);
                              return;
                            }
                            if (value == 'delete') {
                              final yes = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Delete note?'),
                                  content: const Text(
                                    'This removes the note from your device and account after syncing.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, false),
                                      child: const Text('Cancel'),
                                    ),
                                    FilledButton(
                                      onPressed: () =>
                                          Navigator.pop(context, true),
                                      child: const Text('Delete'),
                                    ),
                                  ],
                                ),
                              );
                              if (yes == true && context.mounted) {
                                await report(
                                  context,
                                  () => vm.deleteNote(note),
                                );
                              }
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'edit',
                              enabled: !pending,
                              child: const Text('Edit note'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              enabled: !pending,
                              child: const Text('Delete note'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    SelectableText(
                      s(note, 'body'),
                      style: const TextStyle(fontSize: 16, height: 1.5),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (note['atSeconds'] != null)
                          Tag(
                            timeLabel(n(note, 'atSeconds')),
                            icon: Icons.schedule,
                          ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: () => openLesson(context, vm, l),
                          icon: const Icon(Icons.arrow_outward, size: 16),
                          label: const Text('Open lesson'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

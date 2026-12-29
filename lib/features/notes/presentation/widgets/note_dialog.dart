

import 'package:learn_relay/core/utils/json.dart';
import 'package:learn_relay/features/learning/riverpod/learning_controller.dart';
import 'package:material_ui/material_ui.dart';

Future<void> noteDialog(
  BuildContext context,
  LearningController vm,
  J lesson, {
  J? note,
  int? at,
}) async {
  final controller = TextEditingController(
    text: note == null ? '' : s(note, 'body'),
  );
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(note == null ? 'Make a study note' : 'Edit note'),
      content: TextField(
        controller: controller,
        autofocus: true,
        minLines: 3,
        maxLines: 7,
        maxLength: 10000,
        decoration: const InputDecoration(
          hintText: 'What do you want to remember?',
        ),
        textCapitalization: TextCapitalization.sentences,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            if (controller.text.trim().isEmpty) return;
            try {
              await vm.saveNote(
                s(lesson, 'id'),
                controller.text,
                existing: note,
                at: at ?? (note?['atSeconds'] as num?)?.toInt(),
              );
              if (context.mounted) Navigator.pop(context);
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(e.toString())));
              }
            }
          },
          child: const Text('Save note'),
        ),
      ],
    ),
  );
  controller.dispose();
}

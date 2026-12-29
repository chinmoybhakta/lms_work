import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:learn_relay/core/utils/json.dart';
import 'package:learn_relay/features/learning/riverpod/learning_provider.dart';


final noteSearchProvider = StateProvider.autoDispose<String>((ref) => '');
final visibleNotesProvider = Provider.autoDispose<List<J>>((ref) {
  final vm = ref.watch(learningControllerProvider);
  final query = ref.watch(noteSearchProvider).trim().toLowerCase();
  return vm.notes
      .where((note) =>
          '${s(note, 'body')} ${s(vm.lesson(s(note, 'lessonId')), 'title')}'
              .toLowerCase()
              .contains(query))
      .toList();
});

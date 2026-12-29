

import 'package:go_router/go_router.dart';
import 'package:learn_relay/core/routes/route_name.dart';
import 'package:learn_relay/core/utils/json.dart';
import 'package:learn_relay/features/learning/riverpod/learning_controller.dart';
import 'package:material_ui/material_ui.dart';

Future<void> openLesson(
    BuildContext context, LearningController vm, J l) async {
  if (!vm.canAccess(l)) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Enroll to unlock this lesson.')),
    );
    return;
  }
  try {
    await vm.openLesson(s(l, 'id'));
    if (context.mounted) {
      await context.pushNamed(RouteName.lesson,
          pathParameters: {'lessonId': s(l, 'id')});
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }
}

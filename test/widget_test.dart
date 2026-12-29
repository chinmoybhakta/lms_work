import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learn_relay/app/app.dart';
import 'package:learn_relay/features/learning/riverpod/learning_controller.dart';
import 'package:learn_relay/features/learning/riverpod/learning_provider.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('LearnRelay app builds', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('registration and password recovery are reachable', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    final createAccount = find.text('Create a student account');
    await tester.ensureVisible(createAccount);
    await tester.pumpAndSettle();
    await tester.tap(createAccount);
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);

    final signIn = find.text('Already have an account? Sign in');
    await tester.ensureVisible(signIn);
    await tester.pumpAndSettle();
    await tester.tap(signIn);
    await tester.pumpAndSettle();
    final resetPassword = find.text('Forgot password?');
    await tester.ensureVisible(resetPassword);
    await tester.pumpAndSettle();
    await tester.tap(resetPassword);
    await tester.pumpAndSettle();
    expect(find.text('Reset password'), findsOneWidget);
  });
}

Widget _app() => ProviderScope(
  overrides: [
    learningControllerProvider.overrideWith((ref) {
      final controller = LearningController(monitor: false);
      controller.initialized = true;
      return controller;
    }),
  ],
  child: const LearnRelayApp(),
);

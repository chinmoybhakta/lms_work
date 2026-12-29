import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:learn_relay/app/student_shell.dart';
import 'package:learn_relay/core/utils/common_widget/common_widgets.dart';
import 'package:learn_relay/features/auth/presentation/login_page.dart';
import 'package:learn_relay/features/auth/presentation/password_recovery_page.dart';
import 'package:learn_relay/features/auth/presentation/register_page.dart';
import 'package:learn_relay/features/courses/presentation/course_detail_page.dart';
import 'package:learn_relay/features/courses/presentation/courses_page.dart';
import 'package:learn_relay/features/dashboard/presentation/dashboard_page.dart';
import 'package:learn_relay/features/learning/riverpod/learning_controller.dart';
import 'package:learn_relay/features/learning/riverpod/learning_provider.dart';
import 'package:learn_relay/features/lesson/presentation/lesson_page.dart';
import 'package:learn_relay/features/network_debug/presentation/network_debug_page.dart';
import 'package:learn_relay/features/notes/presentation/notes_page.dart';
import 'package:learn_relay/features/offline/presentation/offline_page.dart';
import 'package:learn_relay/features/sync/presentation/sync_page.dart';
import 'package:material_ui/material_ui.dart';
import 'route_name.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // A provider notification refreshes redirects, not the router instance.
  final vm = ref.read(learningControllerProvider);
  final router = GoRouter(
    initialLocation: RoutePath.splash,
    refreshListenable: vm,
    redirect: (context, state) {
      final path = state.uri.path;
      if (!vm.initialized) {
        return path == RoutePath.splash ? null : RoutePath.splash;
      }
      if (kDebugMode &&
          const bool.fromEnvironment('API_LOG', defaultValue: true) &&
          path == RoutePath.network) {
        return null;
      }
      const signedOutPaths = {
        RoutePath.login,
        RoutePath.register,
        RoutePath.passwordRecovery,
      };
      if (!vm.signedIn) {
        return signedOutPaths.contains(path) ? null : RoutePath.login;
      }
      if (path == RoutePath.splash || signedOutPaths.contains(path)) {
        return RoutePath.today;
      }
      return null;
    },
    errorBuilder: (context, state) => const _MissingPage('Page unavailable'),
    routes: [
      GoRoute(
          name: RouteName.splash,
          path: RoutePath.splash,
          builder: (_, __) {
            return const Scaffold(
                body: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
              Logo(),
              SizedBox(height: 24),
              CircularProgressIndicator()
            ])));
          }),
      GoRoute(
          name: RouteName.login,
          path: RoutePath.login,
          builder: (_, __) => Consumer(
              builder: (context, ref, _) =>
                  LoginPage(ref.watch(learningControllerProvider)))),
      GoRoute(
          name: RouteName.register,
          path: RoutePath.register,
          builder: (_, __) => Consumer(
              builder: (context, ref, _) =>
                  RegisterPage(ref.watch(learningControllerProvider)))),
      GoRoute(
          name: RouteName.passwordRecovery,
          path: RoutePath.passwordRecovery,
          builder: (_, __) => Consumer(
              builder: (context, ref, _) => PasswordRecoveryPage(
                  ref.watch(learningControllerProvider)))),
      StatefulShellRoute.indexedStack(
        builder: (_, __, navigationShell) => StudentShell(navigationShell),
        branches: [
          _branch(
              RouteName.today,
              RoutePath.today,
              (context, vm) => Dashboard(
                  vm, (index) => context.goNamed(RouteName.tabs[index]))),
          _branch(RouteName.learning, RoutePath.learning,
              (context, vm) => CoursesPage(vm)),
          _branch(
              RouteName.offline,
              RoutePath.offline,
              (context, vm) => OfflinePage(
                  vm, (index) => context.goNamed(RouteName.tabs[index]))),
          _branch(
              RouteName.notes,
              RoutePath.notes,
              (context, vm) => NotesPage(
                  vm, (index) => context.goNamed(RouteName.tabs[index]))),
        ],
      ),
      GoRoute(
          name: RouteName.course,
          path: RoutePath.course,
          builder: (_, state) => Consumer(builder: (context, ref, _) {
                final model = ref.watch(learningControllerProvider);
                final course =
                    model.course(state.pathParameters['courseId'] ?? '');
                return course.isEmpty
                    ? const _MissingPage('Course is not available offline')
                    : CourseDetail(model, course);
              })),
      GoRoute(
          name: RouteName.lesson,
          path: RoutePath.lesson,
          builder: (_, state) => Consumer(builder: (context, ref, _) {
                final model = ref.watch(learningControllerProvider);
                final lesson =
                    model.lesson(state.pathParameters['lessonId'] ?? '');
                return !model.canAccess(lesson)
                    ? const _MissingPage('Lesson is not available')
                    : LessonScreen(model, lesson,
                        key: ValueKey(state.pathParameters['lessonId']));
              })),
      GoRoute(
          name: RouteName.settings,
          path: RoutePath.settings,
          builder: (_, __) => Consumer(
              builder: (context, ref, _) =>
                  SyncPage(ref.watch(learningControllerProvider)))),
      if (kDebugMode &&
          const bool.fromEnvironment('API_LOG', defaultValue: true))
        GoRoute(
            name: RouteName.network,
            path: RoutePath.network,
            builder: (_, __) => const NetworkDebugPage()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

StatefulShellBranch _branch(String name, String path,
    Widget Function(BuildContext, LearningController) page) {
  return StatefulShellBranch(routes: [
    GoRoute(
        name: name,
        path: path,
        builder: (_, __) => Consumer(builder: (context, ref, _) {
              final vm = ref.watch(learningControllerProvider);
              return RefreshIndicator(
                onRefresh: () => vm.sync(manual: true),
                child: ListView(
                    key: PageStorageKey(name),
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 17, 20, 24),
                    children: [page(context, vm)]),
              );
            })),
  ]);
}

class _MissingPage extends StatelessWidget {
  const _MissingPage(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('LearnRelay')),
      body: Center(
          child: Padding(
              padding: const EdgeInsets.all(20),
              child: Empty(Icons.cloud_off_outlined, title,
                  'Return to your learning dashboard and sync when you have a connection.',
                  action: FilledButton(
                      onPressed: () => context.goNamed(RouteName.today),
                      child: const Text('Go to Today'))))));
}

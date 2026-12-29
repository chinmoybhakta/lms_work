import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:learn_relay/core/routes/route_config.dart';
import 'package:learn_relay/core/theme/theme.dart';
import 'package:learn_relay/features/learning/riverpod/learning_provider.dart';

class LearnRelayApp extends ConsumerStatefulWidget {
  const LearnRelayApp({super.key});
  @override
  ConsumerState<LearnRelayApp> createState() => _LearnRelayAppState();
}

class _LearnRelayAppState extends ConsumerState<LearnRelayApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Defer notifications until the provider tree's first build completes.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(learningControllerProvider).initialize());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(learningControllerProvider).onResume();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'LearnRelay',
        debugShowCheckedModeBanner: false,
        theme: relayTheme(),
        routerConfig: ref.watch(routerProvider),
      );
}

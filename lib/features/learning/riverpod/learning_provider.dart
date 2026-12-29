import 'package:flutter_riverpod/legacy.dart';
import 'package:learn_relay/core/providers/dependencies.dart';

import 'learning_controller.dart';

/// One lifecycle + cache coordinator for the entire student account. Providers
/// can be overridden in tests without launching a server or native database.
final learningControllerProvider =
    ChangeNotifierProvider<LearningController>((ref) {
  return LearningController(
      api: ref.watch(learningApiProvider),
      store: ref.watch(snapshotStoreProvider),
      media: ref.watch(mediaFilesProvider),
      mediaHttp: ref.watch(mediaHttpProvider));
});

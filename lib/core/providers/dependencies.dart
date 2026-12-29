import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:learn_relay/core/network/learning_api.dart';
import 'package:learn_relay/core/network/media_http_service.dart';
import 'package:learn_relay/core/network/network_logger.dart';
import 'package:learn_relay/core/network/rest_api.dart';
import 'package:learn_relay/core/services/local_storage_services/snapshot_store.dart';
import 'package:learn_relay/features/offline/data/media_native.dart';


final networkLoggerProvider =
    ChangeNotifierProvider<NetworkLogger>((ref) => NetworkLogger());

final learningApiProvider = Provider<LearningApi>((ref) {
  // Read instead of watch: trace updates must never recreate the HTTP client.
  final api = RestApi(logger: ref.read(networkLoggerProvider));
  ref.onDispose(api.close);
  return api;
});
final snapshotStoreProvider = Provider<SnapshotStore>((ref) => DeviceStore());
final mediaHttpProvider = Provider<MediaHttpService>(
    (ref) => MediaHttpService(logger: ref.read(networkLoggerProvider)));
final mediaFilesProvider = Provider<MediaFiles>(
    (ref) => MediaFiles(transfer: ref.watch(mediaHttpProvider)));

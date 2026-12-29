

import 'package:learn_relay/core/network/api_error.dart';
import 'package:learn_relay/core/network/media_http_service.dart';

class MediaFiles {
  MediaFiles({MediaHttpService? transfer});
  Future<String> save(
    String account,
    String id,
    String url,
    String mime,
    int expected,
    void Function(double?) progress,
  ) async =>
      throw const ApiError(
        0,
        'NATIVE_ONLY',
        'Media downloads are available in the mobile app.',
      );
  Future<bool> exists(String path) async => false;
  Future<void> remove(String path) async {}
  Future<void> clear(String account) async {}
}

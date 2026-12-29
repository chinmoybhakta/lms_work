import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../constant/api_endpoints.dart';
import '../utils/json.dart';

class RealtimeService {
  const RealtimeService({this.baseUrl = ApiConfig.baseUrl});
  final String baseUrl;
  Stream<dynamic>? changes(String token) {
    if (token.isEmpty) return null;
    final uri = Uri.parse(baseUrl);
    final channel = WebSocketChannel.connect(uri.replace(
      scheme: uri.scheme == 'https' ? 'wss' : 'ws',
      path: ApiEndpoints.socket,
      query: null,
    ));
    late StreamController<dynamic> controller;
    StreamSubscription? subscription;
    var cancelled = false;
    controller = StreamController(onListen: () async {
      try {
        await channel.ready.timeout(const Duration(seconds: 12));
        if (cancelled) return;
        channel.sink.add(jsonEncode({
          'type': 'auth',
          'data': {'token': token}
        }));
        subscription = channel.stream.listen((raw) {
          try {
            if (obj(jsonDecode(raw.toString()))['type'] == 'sync.changed' &&
                !controller.isClosed) {
              controller.add(true);
            }
          } catch (_) {}
        }, onError: (_) {
          if (!controller.isClosed) controller.close();
        }, onDone: () {
          if (!controller.isClosed) controller.close();
        });
      } catch (_) {
        if (!controller.isClosed) controller.close();
      }
    }, onCancel: () async {
      cancelled = true;
      await subscription?.cancel();
      await channel.sink.close();
    });
    return controller.stream;
  }
}

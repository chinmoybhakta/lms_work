import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import '../constant/api_endpoints.dart';
import '../utils/json.dart';

/// Value object for a completed network attempt. No request/response payload
/// values, headers, email, password, note contents, tokens or signed URLs.
class NetworkTrace {
  final String id, method, route, phase, outcome, requestShape, responseShape;
  final String serverRequestId;
  final int attempt, milliseconds;
  final int? status;
  final DateTime time;

  const NetworkTrace({
    required this.id,
    required this.method,
    required this.route,
    required this.phase,
    required this.attempt,
    required this.milliseconds,
    required this.outcome,
    required this.requestShape,
    required this.responseShape,
    required this.serverRequestId,
    required this.status,
    required this.time,
  });

  bool get succeeded => outcome == 'OK';
  String get title => '$method $route';
  String get summary => '[$id] $method $route attempt=$attempt phase=$phase '
      'status=${status ?? '-'} outcome=$outcome elapsed=${milliseconds}ms'
      '${serverRequestId.isEmpty ? '' : ' requestId=$serverRequestId'}';
  String get details =>
      '$summary\nRequest: $requestShape\nResponse: $responseShape';
}

/// Ephemeral and bounded. Enabled in debug builds only by default. For tests,
/// an explicit enabled flag permits injection; production bootstrap never
/// enables it in a profile or release build.
class NetworkLogger extends ChangeNotifier {
  NetworkLogger({bool? enabled, this.capacity = 100, this.console = true})
      : enabled = enabled ??
            (kDebugMode &&
                const bool.fromEnvironment('API_LOG', defaultValue: true));
  final bool enabled, console;
  final int capacity;
  final List<NetworkTrace> _traces = [];
  int _counter = 0;
  bool _closed = false;

  List<NetworkTrace> get entries => List.unmodifiable(_traces.reversed);
  String nextId() => 'LR-${(++_counter).toString().padLeft(4, '0')}';

  void record(NetworkTrace event) {
    if (!enabled || _closed) return;
    _traces.add(event);
    if (_traces.length > capacity) _traces.removeAt(0);
    if (console) {
      developer.log(event.details, name: 'LearnRelay.HTTP');
    }
    notifyListeners();
  }

  void clear() {
    if (_closed) return;
    _traces.clear();
    notifyListeners();
  }

  static String safeCode(String value) =>
      RegExp(r'^[A-Z][A-Z0-9_]{0,63}$').hasMatch(value) ? value : 'HTTP_ERROR';

  // Only correlation IDs matching the server's documented UUID shape are
  // exposed. Do not copy arbitrary server-controlled header values to logs.
  static String safeRequestId(String value) =>
      RegExp(r'^[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{12}$')
              .hasMatch(value)
          ? value
          : '';

  static String route(String path) => ApiEndpoints.logPath(path);

  static String requestSummary(J? body, Map<String, String>? query) {
    const allowed = {
      'name',
      'email',
      'password',
      'deviceName',
      'idToken',
      'code',
      'newPassword',
      'refreshToken',
      'mutations',
      'limit',
      'cursor'
    };
    final bodyKeys = body?.keys.where(allowed.contains).toList() ?? [];
    final queryKeys = query?.keys.where(allowed.contains).toList() ?? [];
    final others = (body?.length ?? 0) -
        bodyKeys.length +
        (query?.length ?? 0) -
        queryKeys.length;
    return 'body fields: ${bodyKeys.isEmpty ? '-' : bodyKeys.join(', ')}; '
        'query fields: ${queryKeys.isEmpty ? '-' : queryKeys.join(', ')}; '
        'other fields: $others'
        '${body?['mutations'] is List ? '; mutations: ${(body!['mutations'] as List).length}' : ''}';
  }

  static String responseSummary(J? envelope, int bytes) {
    if (envelope == null) return 'non-JSON/empty; $bytes bytes';
    final data = envelope['data'];
    final kind = data is List
        ? 'list (${data.length})'
        : data is Map
            ? 'object (${data.length} fields)'
            : data == null
                ? 'none'
                : 'scalar';
    final results = data is Map && data['results'] is List
        ? '; results: ${(data['results'] as List).length}'
        : '';
    final changes = data is Map && data['changes'] is List
        ? '; changes: ${(data['changes'] as List).length}'
        : '';
    return 'success=${envelope['success'] == true}; data=$kind; $bytes bytes$results$changes';
  }

  @override
  void dispose() {
    _closed = true;
    _traces.clear();
    super.dispose();
  }
}

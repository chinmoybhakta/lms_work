import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constant/api_endpoints.dart';
import '../utils/json.dart';
import 'api_error.dart';
import 'network_logger.dart';

/// One backend transport: URI construction, request encoding, timeout,
/// envelope decoding, error mapping and redacted diagnostic events.
class HttpService {
  HttpService({
    required http.Client client,
    required this.logger,
    this.baseUrl = ApiConfig.baseUrl,
    this.timeout = ApiConfig.timeout,
  }) : _client = client;

  final http.Client _client;
  final NetworkLogger logger;
  final String baseUrl;
  final Duration timeout;

  Future<dynamic> request(
    String method,
    String path, {
    J? body,
    Map<String, String>? query,
    String? token,
    String? traceId,
    int attempt = 1,
    String phase = 'request',
  }) async {
    final id = traceId ?? logger.nextId();
    final watch = Stopwatch()..start();
    int? status;
    String outcome = 'UNKNOWN', requestId = '', responseShape = 'No response';
    final requestShape = NetworkLogger.requestSummary(body, query);
    try {
      final base = Uri.parse(baseUrl);
      // Backend paths are relative to API_BASE. No external redirects that
      // might accidentally forward authentication.
      if (!['https', 'http'].contains(base.scheme) ||
          !base.hasAuthority ||
          base.userInfo.isNotEmpty ||
          base.hasQuery ||
          base.hasFragment ||
          !path.startsWith('/') ||
          path.startsWith('//') ||
          path.contains('?') ||
          path.contains('#')) {
        throw const ApiError(0, 'INVALID_URL', 'Invalid API configuration.');
      }
      final uri = Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}$path')
          .replace(queryParameters: query);
      final request = http.Request(method, uri)..followRedirects = false;
      request.headers['Accept'] = 'application/json';
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      if (body != null) {
        request.headers['Content-Type'] = 'application/json; charset=utf-8';
        request.body = jsonEncode(body);
      }
      final response = await (() async =>
              http.Response.fromStream(await _client.send(request)))()
          .timeout(timeout);
      status = response.statusCode;
      requestId =
          NetworkLogger.safeRequestId(response.headers['x-request-id'] ?? '');
      if (status == 204) {
        outcome = 'OK';
        responseShape = 'No content';
        return null;
      }
      J? envelope;
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map) envelope = obj(decoded);
      } on FormatException {/* handled as malformed response below */}
      responseShape =
          NetworkLogger.responseSummary(envelope, response.bodyBytes.length);
      if (status >= 200 && status < 300 && envelope?['success'] == true) {
        outcome = 'OK';
        return envelope?['data'];
      }
      if (status >= 200 && status < 300 && envelope == null) {
        throw ApiError(502, 'MALFORMED_RESPONSE',
            'The server returned an unreadable response.',
            requestId: requestId);
      }
      final error = obj(envelope?['error']);
      final code = s(error, 'code', 'HTTP_ERROR');
      final errorId = NetworkLogger.safeRequestId(s(error, 'requestId'));
      if (errorId.isNotEmpty) requestId = errorId;
      throw ApiError(
        status,
        code,
        s(error, 'message', 'The server could not complete this request.'),
        requestId: requestId,
        retryAfter: int.tryParse(response.headers['retry-after'] ?? ''),
      );
    } on ApiError catch (e) {
      outcome = NetworkLogger.safeCode(e.code);
      rethrow;
    } on TimeoutException {
      outcome = 'TIMEOUT';
      throw const ApiError(0, 'TIMEOUT',
          'The connection is taking too long. Your saved work is safe.');
    } on http.ClientException {
      outcome = 'NETWORK';
      throw const ApiError(0, 'NETWORK',
          'Cannot reach the learning server. Check your connection.');
    } on FormatException {
      outcome = 'INVALID_URL';
      throw const ApiError(0, 'INVALID_URL', 'Invalid API configuration.');
    } on Exception {
      outcome = 'NETWORK';
      throw const ApiError(0, 'NETWORK',
          'Cannot reach the learning server. Check your connection.');
    } finally {
      logger.record(NetworkTrace(
        id: id,
        method: method,
        route: NetworkLogger.route(path),
        phase: phase,
        attempt: attempt,
        milliseconds: watch.elapsedMilliseconds,
        outcome: outcome,
        requestShape: requestShape,
        responseShape: responseShape,
        serverRequestId: requestId,
        status: status,
        time: DateTime.now(),
      ));
    }
  }

  void close() => _client.close();
}

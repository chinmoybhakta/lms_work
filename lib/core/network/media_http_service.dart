import 'dart:async';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'api_error.dart';
import 'network_logger.dart';

/// Transfer signed media without LMS authentication headers. Signed URLs
/// contain credentials, so the actual URL is never included in diagnostics.
class MediaHttpService {
  MediaHttpService({this.logger, http.Client Function()? clientFactory})
      : _clientFactory = clientFactory ?? http.Client.new;
  final NetworkLogger? logger;
  final http.Client Function() _clientFactory;

  Future<int> transfer({
    required String url,
    required int maxBytes,
    required String phase,
    required void Function(List<int>) onChunk,
    int expectedBytes = 0,
    void Function(double?)? progress,
  }) async {
    final client = _clientFactory();
    final id = logger?.nextId() ?? 'media';
    final watch = Stopwatch()..start();
    int? status;
    int received = 0;
    String outcome = 'UNKNOWN';
    try {
      final uri = Uri.tryParse(url);
      if (uri == null ||
          !['http', 'https'].contains(uri.scheme) ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty) {
        throw const ApiError(0, 'INVALID_MEDIA', 'Invalid media address.');
      }
      final response = await client
          .send(http.Request('GET', uri))
          .timeout(const Duration(seconds: 20));
      status = response.statusCode;
      if (status != 200) {
        throw ApiError(status, 'MEDIA_HTTP_ERROR',
            'Media unavailable. Refresh the link or try again when connected.');
      }
      final total =
          response.contentLength ?? (expectedBytes > 0 ? expectedBytes : null);
      if (total != null && total > maxBytes) {
        throw const ApiError(0, 'LARGE_FILE',
            'The media exceeds the allowed size. Download or choose a smaller file.');
      }
      await for (final chunk
          in response.stream.timeout(const Duration(seconds: 25))) {
        received += chunk.length;
        if (received > maxBytes) {
          throw const ApiError(
              0, 'LARGE_FILE', 'The media exceeds the allowed size.');
        }
        onChunk(chunk);
        progress?.call(total != null && total > 0
            ? (received / total).clamp(0.0, 1.0).toDouble()
            : null);
      }
      if (received == 0 || (total != null && received != total)) {
        throw const ApiError(
            0, 'INCOMPLETE', 'Incomplete media transfer. Please retry.');
      }
      outcome = 'OK';
      return received;
    } on ApiError catch (e) {
      outcome = e.code;
      rethrow;
    } on TimeoutException {
      outcome = 'TIMEOUT';
      throw const ApiError(
          0, 'TIMEOUT', 'Media transfer timed out. Please retry.');
    } on http.ClientException {
      outcome = 'NETWORK';
      throw const ApiError(
          0, 'NETWORK', 'Media transfer was interrupted. Please retry.');
    } on Exception {
      outcome = 'MEDIA_IO';
      throw const ApiError(0, 'MEDIA_IO',
          'Media could not be transferred or saved. Please retry.');
    } finally {
      client.close();
      logger?.record(NetworkTrace(
          id: id,
          method: 'GET',
          route: '/[signed-media]',
          phase: phase,
          attempt: 1,
          milliseconds: watch.elapsedMilliseconds,
          outcome: outcome,
          requestShape: 'Signed URL withheld; limit: $maxBytes bytes',
          responseShape: 'Received: $received bytes',
          serverRequestId: '',
          status: status,
          time: DateTime.now()));
    }
  }

  Future<Uint8List> readPdf(String url, {int expectedBytes = 0}) async {
    const maxBytes = 30 * 1024 * 1024;
    if (expectedBytes > maxBytes) {
      throw const ApiError(
          0, 'PDF_SIZE', 'Download this PDF first to open it safely.');
    }
    final buffer = BytesBuilder(copy: false);
    await transfer(
        url: url,
        maxBytes: maxBytes,
        phase: 'pdf-read',
        expectedBytes: expectedBytes,
        onChunk: buffer.add);
    return buffer.takeBytes();
  }
}

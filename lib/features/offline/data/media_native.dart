import 'dart:io';
import 'package:learn_relay/core/network/media_http_service.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class MediaFiles {
  MediaFiles({MediaHttpService? transfer})
      : _transfer = transfer ?? MediaHttpService();
  final MediaHttpService _transfer;
  Future<Directory> _directory(String account) async => Directory(p.join(
        (await getApplicationSupportDirectory()).path,
        'learning_media',
        _safe(account),
      ));
  static String _safe(String value) =>
      value.replaceAll(RegExp('[^a-zA-Z0-9_-]'), '_');

  Future<String> save(String account, String id, String url, String mime,
      int expected, void Function(double?) progress) async {
    final dir = await _directory(account);
    await dir.create(recursive: true);
    final ext = mime.contains('pdf')
        ? 'pdf'
        : mime.contains('webm')
            ? 'webm'
            : mime.contains('wav')
                ? 'wav'
                : mime.contains('mp4') && mime.startsWith('audio')
                    ? 'm4a'
                    : mime.startsWith('audio')
                        ? 'mp3'
                        : 'mp4';
    final target = File(p.join(dir.path, '${_safe(id)}.$ext'));
    final part = File('${target.path}.part');
    IOSink? sink;
    try {
      sink = part.openWrite();
      await _transfer.transfer(
          url: url,
          expectedBytes: expected,
          maxBytes: 250 * 1024 * 1024,
          phase: 'download',
          onChunk: (bytes) => sink!.add(bytes),
          progress: progress);
      await sink.flush();
      await sink.close();
      sink = null;
      await part.rename(target.path);
      return target.path;
    } catch (_) {
      await sink?.close();
      if (await part.exists()) await part.delete();
      rethrow;
    }
  }

  Future<bool> exists(String path) => File(path).exists();
  Future<void> remove(String path) async {
    final f = File(path);
    if (await f.exists()) await f.delete();
  }

  Future<void> clear(String account) async {
    final d = await _directory(account);
    if (await d.exists()) await d.delete(recursive: true);
  }
}

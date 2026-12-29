import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../utils/json.dart';

abstract class SessionVault {
  Future<J?> read();
  Future<void> write(J data);
  Future<void> clear();
}

class SecureVault implements SessionVault {
  final _storage = const FlutterSecureStorage();
  static const _key = 'learnrelay_session';

  @override
  Future<J?> read() async {
    final raw = await _storage.read(key: _key);
    return raw == null ? null : obj(jsonDecode(raw));
  }

  @override
  Future<void> write(J data) =>
      _storage.write(key: _key, value: jsonEncode(data));
  @override
  Future<void> clear() => _storage.delete(key: _key);
}

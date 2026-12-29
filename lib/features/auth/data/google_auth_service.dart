import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class GoogleAuthService {
  GoogleAuthService._();

  static final instance = GoogleAuthService._();
  static const _webClientId =
      String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const _serverClientId =
      String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
  static const _iosClientId =
      String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  Future<void>? _initialization;

  bool get isConfigured {
    if (kIsWeb) return _webClientId.isNotEmpty;
    if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      return _iosClientId.isNotEmpty && _serverClientId.isNotEmpty;
    }
    return defaultTargetPlatform == TargetPlatform.android &&
        _serverClientId.isNotEmpty;
  }

  Stream<GoogleSignInAuthenticationEvent> get authenticationEvents =>
      _googleSignIn.authenticationEvents;

  Future<void> initialize() => _initialization ??= _googleSignIn.initialize(
        clientId: kIsWeb
            ? _webClientId
            : defaultTargetPlatform == TargetPlatform.iOS ||
                    defaultTargetPlatform == TargetPlatform.macOS
                ? _iosClientId
                : null,
        serverClientId: kIsWeb ? null : _serverClientId,
      );

  Future<String> authenticate() async {
    await initialize();
    if (!_googleSignIn.supportsAuthenticate()) {
      throw StateError('Use the Google sign-in button to continue.');
    }
    final account = await _googleSignIn.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Google did not return an ID token.');
    }
    return idToken;
  }
}

import '../utils/json.dart';
export '../utils/json.dart';
export 'api_error.dart';

/// Injectable API contract. Feature repositories are independent of HTTP.
abstract class LearningApi {
  J? get session;
  Future<void> restore();
  Future<J> login(String email, String password);
  Future<J> register(String name, String email, String password);
  Future<J> loginWithGoogle(String idToken);
  Future<void> requestPasswordReset(String email);
  Future<void> resetPassword(
      String email, String code, String newPassword);
  Future<void> logout();
  Future<void> logoutAll();
  Future<List<J>> sessions();
  Future<dynamic> call(String method, String path,
      {J? body, Map<String, String>? query});
  Stream<dynamic>? changes();
}

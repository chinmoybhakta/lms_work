abstract final class ApiConfig {
  static const baseUrl = String.fromEnvironment(
    'API_BASE',
    defaultValue: 'https://jobs-task-api.bornocode.com/api/v1',
  );
  static const timeout = Duration(seconds: 18);
}

abstract final class ApiEndpoints {
  static const register = '/auth/register';
  static const google = '/auth/google';
  static const forgotPassword = '/auth/forgot-password';
  static const resetPassword = '/auth/reset-password';
  static const login = '/auth/login';
  static const refresh = '/auth/refresh';
  static const logout = '/auth/logout';
  static const logoutAll = '/auth/logout-all';
  static const sessions = '/auth/sessions';
  static const syncPull = '/sync/pull';
  static const syncPush = '/sync/push';
  static const socket = '/ws';

  static String enroll(String id) =>
      '/courses/${Uri.encodeComponent(id)}/enroll';
  static String checkout(String id) =>
      '/courses/${Uri.encodeComponent(id)}/checkout';
  static String playback(String id) =>
      '/lessons/${Uri.encodeComponent(id)}/playback';

  /// Never log user-derived IDs or arbitrary paths. Unknown routes are hidden.
  static String logPath(String path) {
    if ([
      register,
      google,
      forgotPassword,
      resetPassword,
      login,
      refresh,
      logout,
      logoutAll,
      sessions,
      syncPull,
      syncPush,
      socket
    ].contains(path)) {
      return path;
    }
    if (RegExp(r'^/auth/sessions/[^/]+$').hasMatch(path)) {
      return '/auth/sessions/:id';
    }
    if (RegExp(r'^/courses/[^/]+/(enroll|checkout)$').hasMatch(path)) {
      return '/courses/:id/${path.split('/').last}';
    }
    if (RegExp(r'^/lessons/[^/]+/playback$').hasMatch(path)) {
      return '/lessons/:id/playback';
    }
    return '/[unlisted-endpoint]';
  }
}

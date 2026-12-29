abstract final class RouteName {
  static const splash = 'splash';
  static const login = 'sign-in';
  static const register = 'register';
  static const passwordRecovery = 'password-recovery';
  static const today = 'today';
  static const learning = 'learning';
  static const offline = 'offline';
  static const notes = 'notes';
  static const course = 'course-detail';
  static const lesson = 'lesson-detail';
  static const settings = 'learning-sync';
  static const network = 'network-debug';
  static const tabs = [today, learning, offline, notes];
}

abstract final class RoutePath {
  static const splash = '/splash';
  static const login = '/sign-in';
  static const register = '/register';
  static const passwordRecovery = '/password-recovery';
  static const today = '/today';
  static const learning = '/learning';
  static const offline = '/offline';
  static const notes = '/notes';
  static const course = '/course/:courseId';
  static const lesson = '/lesson/:lessonId';
  static const settings = '/learning-sync';
  static const network = '/debug/network';
}

/// Every route path in one place (docs/architecture/flutter-migration-plan.md section 4).
class Routes {
  const Routes._();

  // Bottom-nav tabs (StatefulShellRoute.indexedStack).
  static const help = '/help';
  static const startNow = '/help/start-now';
  static const whatToGive = '/help/what-to-give';
  static const videos = '/help/videos';

  static const logs = '/logs';
  static const myLogs = '/logs/mine';

  static const community = '/community';

  static const profile = '/profile';
  static const editProfile = '/profile/edit';
  static const changePassword = '/profile/password';
  static const badges = '/profile/badges';

  // Full-screen flows (above the bottom bar).
  static const logNew = '/log/new';
  static const logPeople = '/log/new/people';
  static const logConsent = '/log/new/consent';
  static const logSubmitted = '/log/submitted';

  /// Submitted without a connection: saved on the phone, sent when back online.
  static const logSubmittedQueued = '$logSubmitted?queued=1';
  static const login = '/login';

  /// `/log/new?step=n` (n = 1..7).
  static String logStep(int n) => '$logNew?step=$n';

  /// `/log/new/people/new` to add, `/log/new/people/2` to edit person 3.
  static String logPerson([int? index]) => '$logPeople/${index ?? 'new'}';

  static const signUp = '$login?mode=signup';
  static String loginFrom(String from) => '$login?from=${Uri.encodeComponent(from)}';

  /// Paths that need a signed-in user.
  static bool needsSignIn(String path) =>
      path.startsWith(logNew) || path == myLogs || path.startsWith(editProfile) || path.startsWith(changePassword);
}

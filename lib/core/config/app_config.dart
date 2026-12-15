/// Build-time configuration, passed with --dart-define.
///
/// Prod:  flutter run --dart-define=INTERACTION_LOG_COLLECTION=InteractionLog --dart-define=HELP_REQUEST_COLLECTION=HelpRequest
/// Dev is the default so a developer never writes to prod by accident
/// (same idea as BuildConfig.INTERACTION_LOG_COLLECTION in the Kotlin app).
class AppConfig {
  const AppConfig._();

  static const interactionLogCollection =
      String.fromEnvironment('INTERACTION_LOG_COLLECTION', defaultValue: 'InteractionLogDev');
  static const helpRequestCollection =
      String.fromEnvironment('HELP_REQUEST_COLLECTION', defaultValue: 'HelpRequestDev');
  static const outreachCollection =
      String.fromEnvironment('OUTREACH_COLLECTION', defaultValue: 'outreachEventsDev');

  /// Legacy log collections, still read for history, the public list and Your Impact.
  static const visitLogWebProd = 'visitLogWebProd';
  static const visitLogBookNew = 'VisitLogBook_New';
  static const visitLogBook = 'VisitLogBook';

  static const users = 'users';
  static const pageContent = 'page_content';
  static const communityHelp = 'communityHelp';
  static const communityRequest = 'communityRequest';

  /// Community "Need Help" posts (AddHelpRequestFragment writes here; no Dev variant in the Kotlin app).
  static const helpRequests = 'helpRequests';

  /// «proposed» collections (see docs/architecture/mvvm-v2.md section 3).
  static const communityStatsDoc = 'communityStats/global';
  static const activity = 'activity';

  /// Current firestore.rules only allow a fixed field list on InteractionLog.
  /// Turn on after the rules accept timezone, locationDescription, otherSupport, createdAt.
  static const writeProposedFields = bool.fromEnvironment('WRITE_PROPOSED_FIELDS');

  /// «proposed»: leaders' logs are saved as approved, as their events already are.
  static const autoApproveLeaderLogs = bool.fromEnvironment('AUTO_APPROVE_LEADER_LOGS');

  static const donateUrl = 'https://streetcare.us/donations';
  static const youTubeApiKey = String.fromEnvironment('YOUTUBE_API_KEY');
}

import '../../../core/result/result.dart';

/// outreachEvents[Dev] document (fields as written by AddEventFragment.kt).
class OutreachEvent {
  const OutreachEvent({
    required this.id,
    required this.title,
    this.start,
    this.end,
    this.city = '',
    this.state = '',
    this.helpType = '',
    this.totalSlots = 0,
    this.participantCount = 0,
  });

  final String id;
  final String title;
  final DateTime? start;
  final DateTime? end;
  final String city;
  final String state;
  final String helpType;
  final int totalSlots;
  final int participantCount;

  String get place => [city, state].where((s) => s.isNotEmpty).join(', ');
  int get spotsLeft => (totalSlots - participantCount).clamp(0, 1 << 30);
}

/// helpRequests document ("Need Help" posts, AddHelpRequestFragment.kt).
class CommunityHelpRequest {
  const CommunityHelpRequest({
    required this.id,
    required this.title,
    this.description = '',
    this.city = '',
    this.state = '',
    this.skills = const [],
    this.status = '',
    this.createdAt,
  });

  final String id;
  final String title;
  final String description;
  final String city;
  final String state;
  final List<String> skills;
  final String status;
  final DateTime? createdAt;

  String get place => [city, state].where((s) => s.isNotEmpty).join(', ');
}

/// «proposed» communityStats/global, kept up to date by a Cloud Function.
class CommunityStats {
  const CommunityStats({this.volunteers = 0, this.outreaches = 0, this.peopleHelped = 0});
  final int volunteers;
  final int outreaches;
  final int peopleHelped;
}

/// «proposed» activity collection: short public feed lines, no personal details.
class ActivityItem {
  const ActivityItem({required this.text, this.at});
  final String text;
  final DateTime? at;
}

abstract interface class EventRepository {
  Future<Result<List<OutreachEvent>>> upcoming({int limit = 20});
}

abstract interface class HelpRequestRepository {
  Future<Result<List<CommunityHelpRequest>>> recent({int limit = 20});
}

abstract interface class CommunityStatsRepository {
  /// Null when the «proposed» document does not exist yet.
  Future<Result<CommunityStats?>> global();
  Future<Result<List<ActivityItem>>> recentActivity({int limit = 10});
}

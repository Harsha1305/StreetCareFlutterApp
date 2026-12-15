import '../../../core/result/result.dart';
import '../../../core/view_model.dart';
import '../domain/community.dart';

enum CommunityTab { wantToHelp, needHelp, activity }

class CommunityUiState {
  const CommunityUiState({
    this.tab = CommunityTab.wantToHelp,
    this.stats,
    this.events = const [],
    this.requests = const [],
    this.activity = const [],
    this.isLoading = false,
    this.error,
  });

  final CommunityTab tab;

  /// Null until the «proposed» communityStats/global document exists: the strip is hidden.
  final CommunityStats? stats;
  final List<OutreachEvent> events;
  final List<CommunityHelpRequest> requests;
  final List<ActivityItem> activity;
  final bool isLoading;
  final String? error;

  CommunityUiState copyWith({
    CommunityTab? tab,
    CommunityStats? stats,
    List<OutreachEvent>? events,
    List<CommunityHelpRequest>? requests,
    List<ActivityItem>? activity,
    bool? isLoading,
    String? error,
  }) =>
      CommunityUiState(
        tab: tab ?? this.tab,
        stats: stats ?? this.stats,
        events: events ?? this.events,
        requests: requests ?? this.requests,
        activity: activity ?? this.activity,
        isLoading: isLoading ?? this.isLoading,
        error: error,
      );
}

/// Community tab: stats strip, upcoming outreaches ("Want to Help"),
/// help requests ("Need Help") and recent activity.
class CommunityViewModel extends ViewModel<CommunityUiState> {
  CommunityViewModel(this._events, this._requests, this._stats) : super(const CommunityUiState());

  final EventRepository _events;
  final HelpRequestRepository _requests;
  final CommunityStatsRepository _stats;

  void selectTab(CommunityTab tab) => state = state.copyWith(tab: tab, error: state.error);

  Future<void> load() async {
    state = state.copyWith(isLoading: true);
    final results = await Future.wait([
      _events.upcoming(),
      _requests.recent(),
      _stats.global(),
      _stats.recentActivity(),
    ]);
    final events = results[0] as Result<List<OutreachEvent>>;
    final requests = results[1] as Result<List<CommunityHelpRequest>>;
    final stats = results[2] as Result<CommunityStats?>;
    final activity = results[3] as Result<List<ActivityItem>>;

    state = CommunityUiState(
      tab: state.tab,
      events: events is Success<List<OutreachEvent>> ? events.value : state.events,
      requests: requests is Success<List<CommunityHelpRequest>> ? requests.value : state.requests,
      // «proposed» sources: missing or denied simply hides the section.
      stats: stats is Success<CommunityStats?> ? stats.value : null,
      activity: activity is Success<List<ActivityItem>> ? activity.value : const [],
      error: events is Failure || requests is Failure ? "Couldn't load everything. Pull to retry." : null,
    );
  }
}

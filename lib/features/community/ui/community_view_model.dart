import 'dart:async';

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
    this.eventsFailed = false,
    this.requestsFailed = false,
  });

  final CommunityTab tab;

  /// Null until the «proposed» communityStats/global document exists: the strip is hidden.
  final CommunityStats? stats;
  final List<OutreachEvent> events;
  final List<CommunityHelpRequest> requests;
  final List<ActivityItem> activity;
  final bool isLoading;

  /// The last load of that list failed (each tab shows only its own error).
  final bool eventsFailed;
  final bool requestsFailed;

  CommunityUiState copyWith({CommunityTab? tab, bool? isLoading}) => CommunityUiState(
        tab: tab ?? this.tab,
        stats: stats,
        events: events,
        requests: requests,
        activity: activity,
        isLoading: isLoading ?? this.isLoading,
        eventsFailed: eventsFailed,
        requestsFailed: requestsFailed,
      );
}

/// Community tab: stats strip, upcoming outreaches ("Want to Help"),
/// help requests ("Need Help") and recent activity.
class CommunityViewModel extends ViewModel<CommunityUiState> {
  CommunityViewModel(this._events, this._requests, this._stats) : super(const CommunityUiState());

  final EventRepository _events;
  final HelpRequestRepository _requests;
  final CommunityStatsRepository _stats;

  /// Bumped by every [load]; a response from an older load is dropped.
  int _generation = 0;

  void selectTab(CommunityTab tab) => state = state.copyWith(tab: tab);

  Future<void> load() async {
    final gen = ++_generation;
    state = state.copyWith(isLoading: true);
    final (events, requests, stats, activity) =
        await (_events.upcoming(), _requests.recent(), _stats.global(), _stats.recentActivity()).wait;
    if (gen != _generation) return;

    state = CommunityUiState(
      tab: state.tab,
      // A failed list keeps what it showed before.
      events: _valueOr(events, state.events),
      requests: _valueOr(requests, state.requests),
      // «proposed» sources: missing or denied simply hides the section.
      stats: _valueOr(stats, null),
      activity: _valueOr(activity, const []),
      eventsFailed: events is Failure,
      requestsFailed: requests is Failure,
    );
  }

  static T _valueOr<T>(Result<T> r, T fallback) => switch (r) {
        Success(:final value) => value,
        Failure() => fallback,
      };
}

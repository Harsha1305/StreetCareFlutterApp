import '../../../../core/result/result.dart';
import '../../../../core/view_model.dart';
import '../../../auth/domain/app_user.dart';
import '../../domain/log_repositories.dart';
import '../../domain/public_log_card.dart';

class PublicLogsUiState {
  const PublicLogsUiState({
    this.items = const [],
    this.query = '',
    this.isLoading = false,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
    this.hasMore = false,
    this.cursor,
    this.error,
  });

  final List<PublicLogCard> items;
  final String query;
  final bool isLoading;
  final bool isLoadingMore;

  /// The last "next page" request failed. Scrolling no longer retries it;
  /// the user taps Retry or pulls to refresh.
  final bool loadMoreFailed;
  final bool hasMore;
  final Object? cursor;
  final String? error;

  /// Cards after the search filter (name, city/state, support tags).
  List<PublicLogCard> get visible => items.where((c) => c.matches(query)).toList();

  PublicLogsUiState copyWith({
    List<PublicLogCard>? items,
    String? query,
    bool? isLoading,
    bool? isLoadingMore,
    bool? loadMoreFailed,
    bool? hasMore,
    Object? cursor,
    String? error,
    bool clearError = false,
  }) =>
      PublicLogsUiState(
        items: items ?? this.items,
        query: query ?? this.query,
        isLoading: isLoading ?? this.isLoading,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
        hasMore: hasMore ?? this.hasMore,
        cursor: cursor ?? this.cursor,
        error: clearError ? null : error ?? this.error,
      );
}

/// What the FAB should do.
enum LogFabAction { openForm, loginRequired }

/// Interaction Log tab: approved public logs from all collections.
class PublicLogsViewModel extends ViewModel<PublicLogsUiState> {
  PublicLogsViewModel(this._repo, this._currentUser) : super(const PublicLogsUiState());

  final PublicLogRepository _repo;
  final AppUser? Function() _currentUser;

  /// Bumped by every [load]. A response from an older load (or a page that
  /// belongs to the list before a refresh) is dropped.
  int _generation = 0;

  /// Signed out: "Login Required" dialog (OK goes to Profile).
  LogFabAction onFab() => _currentUser() != null ? LogFabAction.openForm : LogFabAction.loginRequired;

  Future<void> load() async {
    final gen = ++_generation;
    state = state.copyWith(isLoading: true, isLoadingMore: false, loadMoreFailed: false, clearError: true);
    final r = await _repo.approvedLogs();
    if (gen != _generation) return;
    state = switch (r) {
      Success(:final value) => PublicLogsUiState(
          items: value.items,
          query: state.query,
          hasMore: value.hasMore,
          cursor: value.cursor,
        ),
      Failure() => state.copyWith(isLoading: false, error: "Couldn't load logs. Pull to retry."),
    };
  }

  /// Next page. Called while scrolling ([retry] false) and by the Retry button ([retry] true).
  Future<void> loadMore({bool retry = false}) async {
    if (!state.hasMore || state.isLoadingMore || state.isLoading) return;
    if (state.loadMoreFailed && !retry) return;
    final gen = _generation;
    state = state.copyWith(isLoadingMore: true, loadMoreFailed: false);
    final r = await _repo.approvedLogs(cursor: state.cursor);
    if (gen != _generation) return; // the list was refreshed meanwhile
    state = switch (r) {
      // Page 1 also holds legacy logs, so the merged list is sorted again.
      Success(:final value) => state.copyWith(
          items: _newestFirst([...state.items, ...value.items]),
          hasMore: value.hasMore,
          cursor: value.cursor,
          isLoadingMore: false,
        ),
      Failure() => state.copyWith(isLoadingMore: false, loadMoreFailed: true),
    };
  }

  void setQuery(String q) => state = state.copyWith(query: q.trim());

  /// Returns the message to show. A flagged log is removed from the list.
  Future<String> flag(PublicLogCard card) async {
    final u = _currentUser();
    if (u == null) return 'Sign in to flag a log.';
    final r = await _repo.flag(card, u.uid);
    switch (r) {
      case Success():
        state = state.copyWith(
          items: state.items.where((c) => !(c.id == card.id && c.source == card.source)).toList(),
        );
        return 'Thanks. Our team will review this log.';
      case Failure():
        return "Couldn't flag right now. Please try again.";
    }
  }

  static List<PublicLogCard> _newestFirst(List<PublicLogCard> cards) => cards..sort(PublicLogCard.newestFirst);
}

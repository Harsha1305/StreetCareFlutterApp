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
    this.hasMore = false,
    this.cursor,
    this.error,
  });

  final List<PublicLogCard> items;
  final String query;
  final bool isLoading;
  final bool isLoadingMore;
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

  bool get isSignedIn => _currentUser() != null;

  /// Signed out: "Login Required" dialog (OK goes to Profile).
  LogFabAction onFab() => isSignedIn ? LogFabAction.openForm : LogFabAction.loginRequired;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final r = await _repo.approvedLogs();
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

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoadingMore || state.isLoading) return;
    state = state.copyWith(isLoadingMore: true);
    final r = await _repo.approvedLogs(cursor: state.cursor);
    state = switch (r) {
      Success(:final value) => state.copyWith(
          items: [...state.items, ...value.items],
          hasMore: value.hasMore,
          cursor: value.cursor,
          isLoadingMore: false,
        ),
      Failure() => state.copyWith(isLoadingMore: false),
    };
  }

  void setQuery(String q) => state = state.copyWith(query: q.trim());

  /// Returns the message to show.
  Future<String> flag(PublicLogCard card) async {
    final u = _currentUser();
    if (u == null) return 'Sign in to flag a log.';
    final r = await _repo.flag(card, u.uid);
    return switch (r) {
      Success() => 'Thanks. Our team will review this log.',
      Failure() => "Couldn't flag right now. Please try again.",
    };
  }
}

import '../../../../core/result/result.dart';
import '../../../../core/view_model.dart';
import '../../../auth/domain/app_user.dart';
import '../../domain/log_repositories.dart';
import '../../domain/public_log_card.dart';

class MyLogsUiState {
  const MyLogsUiState({this.items = const [], this.isLoading = false, this.error});
  final List<PublicLogCard> items;
  final bool isLoading;
  final String? error;
}

/// `/logs/mine`: the user's own logs from all 4 collections, with status.
class MyLogsViewModel extends ViewModel<MyLogsUiState> {
  MyLogsViewModel(this._repo, this._currentUser) : super(const MyLogsUiState());

  final MyLogRepository _repo;
  final AppUser? Function() _currentUser;

  /// The signed-in user's profile, applied to every card (name and role badge).
  AppUser? get user => _currentUser();

  Future<void> load() async {
    final u = _currentUser();
    if (u == null) return;
    state = MyLogsUiState(items: state.items, isLoading: true);
    final r = await _repo.myLogs(u.uid);
    final me = PublicProfile(name: u.displayName, role: u.role, photoUrl: u.photoUrl);
    state = switch (r) {
      Success(:final value) => MyLogsUiState(items: [for (final c in value) c.withAuthor(me)]),
      Failure() => MyLogsUiState(items: state.items, error: "Couldn't load your logs. Pull to retry."),
    };
  }
}

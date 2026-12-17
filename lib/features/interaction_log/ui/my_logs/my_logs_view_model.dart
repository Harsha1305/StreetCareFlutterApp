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

  /// Bumped by every [load]; a response from an older load is dropped.
  int _generation = 0;

  Future<void> load() async {
    final u = _currentUser();
    if (u == null) return; // the router sends signed-out users to Login
    final gen = ++_generation;
    state = MyLogsUiState(items: state.items, isLoading: true);
    final r = await _repo.myLogs(u.uid);
    if (gen != _generation) return;

    // Every card is the user's own: show their name and role badge on it.
    final me = PublicProfile(
      name: u.displayName.isEmpty ? 'StreetCare volunteer' : u.displayName,
      role: u.role,
      photoUrl: u.photoUrl,
    );
    state = switch (r) {
      Success(:final value) => MyLogsUiState(items: [for (final c in value) c.withAuthor(me)]),
      Failure() => MyLogsUiState(items: state.items, error: "Couldn't load your logs. Pull to retry."),
    };
  }
}

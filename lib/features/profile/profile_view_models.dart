import '../../core/result/result.dart';
import '../../core/view_model.dart';
import '../auth/domain/auth_repository.dart';
import '../interaction_log/domain/log_repositories.dart';
import '../interaction_log/domain/public_log_card.dart';
import '../session/ui/session_view_model.dart';

class ProfileUiState {
  const ProfileUiState({this.impact, this.isBusy = false, this.message});

  /// Your Impact: live sums over the user's own logs (all 4 collections).
  final ImpactStats? impact;
  final bool isBusy;
  final String? message;
}

/// `/profile`: impact, links to My Logs / Edit Profile / Password / Badges, Sign Out, Delete Account.
class ProfileViewModel extends ViewModel<ProfileUiState> {
  ProfileViewModel(this._session, this._users, this._myLogs, this._auth, this._drafts)
      : super(const ProfileUiState());

  final SessionViewModel _session;
  final UserRepository _users;
  final MyLogRepository _myLogs;
  final AuthRepository _auth;
  final LogDraftRepository _drafts;

  Future<void> loadImpact() async {
    final u = _session.user;
    if (u == null) return;
    final r = await _myLogs.impact(u.uid);
    if (r case Success(:final value)) state = ProfileUiState(impact: value);
  }

  Future<void> signOut() => _session.signOut();

  /// Deletes the local draft and users/{uid} while still signed in (owner-only rules need
  /// the uid), then the Auth account. If Auth asks for a recent sign-in, the profile
  /// document is recreated by `createIfMissing` on the next sign-in.
  /// Returns an error message, or null on success.
  Future<String?> deleteAccount() async {
    final u = _session.user;
    if (u == null) return null;
    state = ProfileUiState(impact: state.impact, isBusy: true);
    await _drafts.clear();
    try {
      await _users.deleteUserData(u.uid);
    } catch (_) {
      state = ProfileUiState(impact: state.impact);
      return "Couldn't delete your account. Please try again.";
    }
    final r = await _auth.deleteAccount();
    if (r case Failure(:final failure)) {
      state = ProfileUiState(impact: state.impact);
      return failure.message ?? "Couldn't delete your account.";
    }
    state = const ProfileUiState();
    return null;
  }
}

/// `/profile/edit`: username only (the public name on logs).
class EditProfileViewModel extends ViewModel<ProfileUiState> {
  EditProfileViewModel(this._session, this._users) : super(const ProfileUiState());
  final SessionViewModel _session;
  final UserRepository _users;

  String get currentName => _session.user?.displayName ?? '';

  Future<bool> save(String username) async {
    final u = _session.user;
    if (u == null) return false;
    if (username.trim().length < 2) {
      state = const ProfileUiState(message: 'Name must be at least 2 characters.');
      return false;
    }
    state = const ProfileUiState(isBusy: true);
    final r = await _users.updateUsername(u.uid, username);
    if (r is Failure) {
      state = const ProfileUiState(message: "Couldn't save. Please try again.");
      return false;
    }
    await _session.refreshProfile();
    state = const ProfileUiState();
    return true;
  }
}

/// `/profile/password`: email/password accounts only.
class ChangePasswordViewModel extends ViewModel<ProfileUiState> {
  ChangePasswordViewModel(this._auth) : super(const ProfileUiState());
  final AuthRepository _auth;

  Future<bool> submit({required String current, required String next, required String confirm}) async {
    if (next.length < 8) {
      state = const ProfileUiState(message: 'Use at least 8 characters.');
      return false;
    }
    if (next != confirm) {
      state = const ProfileUiState(message: "Passwords don't match.");
      return false;
    }
    state = const ProfileUiState(isBusy: true);
    final r = await _auth.changePassword(current, next);
    return switch (r) {
      Success() => () {
          state = const ProfileUiState(message: 'Password changed.');
          return true;
        }(),
      Failure(:final failure) => () {
          state = ProfileUiState(message: failure.message ?? "Couldn't change the password.");
          return false;
        }(),
    };
  }
}

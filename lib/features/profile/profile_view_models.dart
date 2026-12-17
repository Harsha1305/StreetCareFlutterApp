import '../../core/result/result.dart';
import '../../core/view_model.dart';
import '../auth/domain/auth_repository.dart';
import '../interaction_log/domain/log_repositories.dart';
import '../interaction_log/domain/public_log_card.dart';
import '../session/ui/session_view_model.dart';

class ProfileUiState {
  const ProfileUiState({this.impact, this.impactFailed = false, this.isBusy = false, this.message});

  /// Your Impact: live sums over the user's own logs (all 4 collections).
  final ImpactStats? impact;

  /// The last impact load failed; the tiles show "–" and a hint to pull down.
  final bool impactFailed;
  final bool isBusy;
  final String? message;
}

/// `/profile`: impact, links to My Logs / Edit Profile / Password / Badges, Sign Out, Delete Account.
class ProfileViewModel extends ViewModel<ProfileUiState> {
  ProfileViewModel(this._session, this._users, this._myLogs, this._auth, this._drafts)
      : super(const ProfileUiState()) {
    _session.addListener(_onSessionChanged);
    _onSessionChanged();
  }

  final SessionViewModel _session;
  final UserRepository _users;
  final MyLogRepository _myLogs;
  final AuthRepository _auth;
  final LogDraftRepository _drafts;

  /// The account the shown impact belongs to.
  String? _uid;

  /// Bumped by every [loadImpact]; a response from an older load is dropped.
  int _generation = 0;

  /// Sign-in, sign-out or account switch: forget the previous account's
  /// numbers right away, then load the new ones.
  void _onSessionChanged() {
    final uid = _session.user?.uid;
    if (uid == _uid) return;
    _uid = uid;
    _generation++;
    state = const ProfileUiState();
    if (uid != null) loadImpact();
  }

  Future<void> loadImpact() async {
    final uid = _uid;
    if (uid == null) return;
    final gen = ++_generation;
    final r = await _myLogs.impact(uid);
    if (gen != _generation) return;
    state = switch (r) {
      Success(:final value) => ProfileUiState(impact: value, isBusy: state.isBusy),
      Failure() => ProfileUiState(impact: state.impact, impactFailed: true, isBusy: state.isBusy),
    };
  }

  void _setBusy(bool busy) =>
      state = ProfileUiState(impact: state.impact, impactFailed: state.impactFailed, isBusy: busy);

  /// Returns an error message, or null on success.
  Future<String?> signOut() async {
    if (state.isBusy) return null;
    _setBusy(true);
    try {
      await _session.signOut();
      return null;
    } catch (_) {
      _setBusy(false);
      return "Couldn't sign out. Please try again.";
    }
  }

  /// Deletes users/{uid} and the local draft while still signed in (owner-only
  /// rules need the uid), then the Auth account.
  ///
  /// Firebase refuses to delete an account without a recent sign-in. That is
  /// checked first, so nothing is deleted unless the whole delete can finish.
  /// Returns an error message, or null on success.
  Future<String?> deleteAccount() async {
    final u = _session.user;
    if (u == null || state.isBusy) return null;
    if (!_auth.signedInRecently) {
      return 'For your security, sign out and sign in again, then delete your account.';
    }
    _setBusy(true);
    try {
      await _users.deleteUserData(u.uid);
      await _drafts.clear();
    } catch (_) {
      _setBusy(false);
      return "Couldn't delete your account. Please try again.";
    }
    final r = await _auth.deleteAccount();
    if (r case Failure(:final failure)) {
      _setBusy(false);
      return failure.message ?? "Couldn't delete your account.";
    }
    return null; // the session change resets the state
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionChanged);
    super.dispose();
  }
}

/// State of the small Edit Profile and Change Password forms.
class FormUiState {
  const FormUiState({this.isBusy = false, this.error});
  final bool isBusy;
  final String? error;
}

/// `/profile/edit`: username only (the public name on logs).
class EditProfileViewModel extends ViewModel<FormUiState> {
  EditProfileViewModel(this._session, this._users) : super(const FormUiState());
  final SessionViewModel _session;
  final UserRepository _users;

  static const maxNameLength = 40;

  String get currentName => _session.user?.displayName ?? '';

  /// Returns true when the name is saved (or unchanged).
  Future<bool> save(String input) async {
    final u = _session.user;
    if (u == null || state.isBusy) return false;
    final name = input.trim();
    if (name.length < 2) {
      state = const FormUiState(error: 'Name must be at least 2 characters.');
      return false;
    }
    if (name == u.displayName) return true; // nothing to write
    state = const FormUiState(isBusy: true);
    final r = await _users.updateUsername(u.uid, name);
    if (r is Failure) {
      state = const FormUiState(error: "Couldn't save. Please try again.");
      return false;
    }
    await _session.refreshProfile();
    state = const FormUiState();
    return true;
  }
}

/// `/profile/password`: email/password accounts only.
class ChangePasswordViewModel extends ViewModel<FormUiState> {
  ChangePasswordViewModel(this._auth) : super(const FormUiState());
  final AuthRepository _auth;

  /// Google-only accounts have no password to change; the screen says so instead of showing the form.
  bool get canChangePassword => _auth.usesPassword;

  /// Returns true when the password was changed.
  Future<bool> submit({required String current, required String next, required String confirm}) async {
    if (state.isBusy) return false;
    final error = validate(current: current, next: next, confirm: confirm);
    if (error != null) {
      state = FormUiState(error: error);
      return false;
    }
    state = const FormUiState(isBusy: true);
    final r = await _auth.changePassword(current, next);
    state = switch (r) {
      Success() => const FormUiState(),
      Failure(:final failure) => FormUiState(error: failure.message ?? "Couldn't change the password."),
    };
    return r is Success;
  }

  /// The first problem with the input, or null if it can be sent.
  static String? validate({required String current, required String next, required String confirm}) {
    if (current.isEmpty) return 'Enter your current password.';
    if (next.length < minPasswordLength) return 'Use at least $minPasswordLength characters.';
    if (next != confirm) return "Passwords don't match.";
    if (next == current) return 'Choose a new password that is different from the current one.';
    return null;
  }
}

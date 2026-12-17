import '../../../core/result/result.dart';
import '../../../core/view_model.dart';
import '../domain/auth_repository.dart';

class LoginUiState {
  const LoginUiState({this.isLoading = false, this.error, this.info});
  final bool isLoading;
  final String? error;
  final String? info;
}

/// Google and email sign-in. Returns true on success; the screen then goes to `from`.
class LoginViewModel extends ViewModel<LoginUiState> {
  LoginViewModel(this._auth, this._users) : super(const LoginUiState());

  final AuthRepository _auth;
  final UserRepository _users;

  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  Future<bool> signInWithGoogle() => _run(_auth.signInWithGoogle);

  Future<bool> signInWithEmail(String email, String password) {
    if (email.trim().isEmpty || password.isEmpty) return _invalid('Enter your email and password.');
    return _run(() => _auth.signInWithEmail(email, password));
  }

  /// Create an account (ports the Kotlin SignUpFragment: name, email, password, optional organization).
  Future<bool> signUpWithEmail({
    required String name,
    required String email,
    required String password,
    String organization = '',
  }) {
    if (name.trim().isEmpty) return _invalid('Enter your name.');
    if (!_emailRe.hasMatch(email.trim())) return _invalid('Enter a valid email address.');
    if (password.length < minPasswordLength) {
      return _invalid('Password must be at least $minPasswordLength characters.');
    }
    return _run(() => _auth.signUpWithEmail(name, email, password), organization: organization);
  }

  void clearMessages() => state = const LoginUiState();

  Future<void> sendPasswordReset(String email) async {
    if (state.isLoading) return;
    if (!_emailRe.hasMatch(email.trim())) {
      state = const LoginUiState(error: 'Enter your email above, then tap Forgot password.');
      return;
    }
    state = const LoginUiState(isLoading: true);
    final r = await _auth.sendPasswordReset(email);
    state = switch (r) {
      // Firebase does not say whether the account exists, and neither do we.
      Success() => const LoginUiState(info: 'If an account exists for this email, a reset link is on its way.'),
      Failure(:final failure) => LoginUiState(error: failure.message ?? "Couldn't send the reset email."),
    };
  }

  Future<bool> _invalid(String message) {
    state = LoginUiState(error: message);
    return Future.value(false);
  }

  Future<bool> _run(Future<Result<SignInResult>> Function() action, {String organization = ''}) async {
    if (state.isLoading) return false; // a fast double tap
    state = const LoginUiState(isLoading: true);
    final r = await action();
    switch (r) {
      case Success(:final value):
        // New-user check: create users/{uid} if it is missing (idempotent).
        try {
          await _users.createIfMissing(value.user, organization: organization);
        } catch (_) {}
        state = const LoginUiState();
        return true;
      case Failure(:final failure):
        // Closing the Google account picker is not an error.
        state = LoginUiState(error: failure.kind == FailureKind.cancelled ? null : failure.message);
        return false;
    }
  }
}

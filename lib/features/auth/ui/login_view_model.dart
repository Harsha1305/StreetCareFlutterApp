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

  Future<bool> signInWithGoogle() => _run(_auth.signInWithGoogle);

  Future<bool> signInWithEmail(String email, String password) =>
      _run(() => _auth.signInWithEmail(email, password));

  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Create an account (ports the Kotlin SignUpFragment: name, email, password, optional organization).
  Future<bool> signUpWithEmail({
    required String name,
    required String email,
    required String password,
    String organization = '',
  }) {
    final error = name.trim().isEmpty
        ? 'Enter your name.'
        : !_emailRe.hasMatch(email.trim())
            ? 'Enter a valid email address.'
            : password.length < 6
                ? 'Password must be at least 6 characters.'
                : null;
    if (error != null) {
      state = LoginUiState(error: error);
      return Future.value(false);
    }
    return _run(() => _auth.signUpWithEmail(name, email, password),
        organization: organization, failurePrefix: "Couldn't create your account.");
  }

  void clearMessages() => state = const LoginUiState();

  Future<void> sendPasswordReset(String email) async {
    if (email.trim().isEmpty) {
      state = const LoginUiState(error: 'Enter your email, then tap Forgot password.');
      return;
    }
    final r = await _auth.sendPasswordReset(email);
    state = r is Success
        ? const LoginUiState(info: 'Password reset email sent.')
        : const LoginUiState(error: "Couldn't send the reset email.");
  }

  Future<bool> _run(
    Future<Result<SignInResult>> Function() action, {
    String organization = '',
    String failurePrefix = 'Login failed.',
  }) async {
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
        state = LoginUiState(
          error: failure.kind == FailureKind.cancelled ? null : '$failurePrefix ${failure.message ?? ''}'.trim(),
        );
        return false;
    }
  }
}

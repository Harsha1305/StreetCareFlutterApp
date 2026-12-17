import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/result/result.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';
import 'auth_data_sources.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._auth, this._google);

  final FirebaseAuthDS _auth;
  final GoogleSignInDS _google;

  AppUser? _map(User? u) => u == null
      ? null
      : AppUser(
          uid: u.uid,
          displayName: u.displayName ?? (u.email?.split('@').first ?? ''),
          email: u.email ?? '',
          photoUrl: u.photoURL,
          phone: u.phoneNumber,
        );

  @override
  Stream<AppUser?> authStateChanges() => _auth.authStateChanges().map(_map);

  @override
  AppUser? get currentUser => _map(_auth.currentUser);

  @override
  Future<Result<SignInResult>> signInWithGoogle() => _guard(() async {
        final tokens = await _google.pickAccount();
        if (tokens == null) return const Failure(AppFailure(FailureKind.cancelled));
        final cred = await _auth.signInWithGoogleTokens(tokens.idToken, tokens.accessToken);
        return Success(SignInResult(
          user: _map(cred.user)!,
          isNewUser: cred.additionalUserInfo?.isNewUser ?? false,
        ));
      });

  @override
  Future<Result<SignInResult>> signInWithEmail(String email, String password) => _guard(() async {
        final cred = await _auth.signInWithEmail(email.trim(), password);
        return Success(SignInResult(user: _map(cred.user)!, isNewUser: false));
      });

  @override
  Future<Result<SignInResult>> signUpWithEmail(String name, String email, String password) => _guard(() async {
        final cred = await _auth.signUpWithEmail(email.trim(), password, name.trim());
        final user = _map(cred.user)!.copyWith(displayName: name.trim());
        return Success(SignInResult(user: user, isNewUser: true));
      });

  @override
  Future<Result<void>> sendPasswordReset(String email) => _guard(() async {
        await _auth.sendPasswordReset(email.trim());
        return const Success(null);
      });

  /// Runs a sign-in style call; every error becomes a [Failure] with a message a volunteer can act on.
  static Future<Result<T>> _guard<T>(Future<Result<T>> Function() body) async {
    try {
      return await body();
    } on FirebaseAuthException catch (e) {
      return Failure(AppFailure(FailureKind.permission, _authMessage(e)));
    } catch (e) {
      return const Failure(AppFailure(FailureKind.unknown, 'Something went wrong. Please try again.'));
    }
  }

  static String _authMessage(FirebaseAuthException e) => switch (e.code) {
        'invalid-credential' || 'wrong-password' || 'user-not-found' || 'INVALID_LOGIN_CREDENTIALS' =>
          'Email or password is incorrect.',
        'email-already-in-use' => 'An account with this email already exists. Sign in instead.',
        'invalid-email' => 'Enter a valid email address.',
        'weak-password' => 'Use a stronger password (at least $minPasswordLength characters).',
        'user-disabled' => 'This account has been disabled. Contact StreetCare for help.',
        'too-many-requests' => 'Too many attempts. Please wait a few minutes and try again.',
        'network-request-failed' => 'No connection. Check your internet and try again.',
        'account-exists-with-different-credential' =>
          'This email already signs in another way. Try email and password, or the other Google account.',
        _ => e.message ?? e.code,
      };

  @override
  Future<Result<void>> changePassword(String current, String next) async {
    try {
      await _auth.changePassword(current, next);
      return const Success(null);
    } on FirebaseAuthException catch (e) {
      return Failure(AppFailure(FailureKind.permission, _changePasswordMessage(e)));
    } catch (_) {
      return const Failure(AppFailure(FailureKind.unknown, "Couldn't change the password. Please try again."));
    }
  }

  static String _changePasswordMessage(FirebaseAuthException e) => switch (e.code) {
        'wrong-password' || 'invalid-credential' => 'Your current password is incorrect.',
        'weak-password' => 'Choose a stronger new password.',
        'too-many-requests' => 'Too many attempts. Please wait a few minutes and try again.',
        'network-request-failed' => 'No connection. Check your internet and try again.',
        'requires-recent-login' || 'no-current-user' => 'Please sign in again, then change your password.',
        _ => e.message ?? "Couldn't change the password.",
      };

  @override
  bool get usesPassword => _auth.hasPasswordProvider;

  @override
  Future<void> signOut() async {
    await _google.signOut();
    await _auth.signOut();
  }

  /// Firebase asks for a new sign-in after about 5 minutes; 4 leaves a margin.
  @override
  bool get signedInRecently {
    final last = _auth.lastSignInTime;
    return last != null && DateTime.now().difference(last) < const Duration(minutes: 4);
  }

  @override
  Future<Result<void>> deleteAccount() async {
    try {
      await _auth.deleteCurrentUser();
      await _google.signOut();
      return const Success(null);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        return const Failure(AppFailure(FailureKind.permission, 'Please sign in again, then delete your account.'));
      }
      return Failure(AppFailure(FailureKind.unknown, e.message ?? e.code));
    } catch (e) {
      return Failure(AppFailure(FailureKind.unknown, e.toString()));
    }
  }
}

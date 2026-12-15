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
  Future<Result<SignInResult>> signInWithGoogle() async {
    try {
      final tokens = await _google.pickAccount();
      if (tokens == null) return const Failure(AppFailure(FailureKind.cancelled));
      final cred = await _auth.signInWithGoogleTokens(tokens.idToken, tokens.accessToken);
      return Success(SignInResult(
        user: _map(cred.user)!,
        isNewUser: cred.additionalUserInfo?.isNewUser ?? false,
      ));
    } on FirebaseAuthException catch (e) {
      return Failure(AppFailure(FailureKind.permission, e.message ?? e.code));
    } catch (e) {
      return Failure(AppFailure(FailureKind.unknown, e.toString()));
    }
  }

  @override
  Future<Result<SignInResult>> signInWithEmail(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmail(email.trim(), password);
      return Success(SignInResult(user: _map(cred.user)!, isNewUser: false));
    } on FirebaseAuthException catch (e) {
      return Failure(AppFailure(FailureKind.permission, e.message ?? e.code));
    }
  }

  @override
  Future<Result<SignInResult>> signUpWithEmail(String name, String email, String password) async {
    try {
      final cred = await _auth.signUpWithEmail(email.trim(), password, name.trim());
      final user = _map(cred.user)!.copyWith(displayName: name.trim());
      return Success(SignInResult(user: user, isNewUser: true));
    } on FirebaseAuthException catch (e) {
      return Failure(AppFailure(FailureKind.permission, _signUpMessage(e)));
    }
  }

  static String _signUpMessage(FirebaseAuthException e) => switch (e.code) {
        'email-already-in-use' => 'An account with this email already exists. Sign in instead.',
        'invalid-email' => 'Enter a valid email address.',
        'weak-password' => 'Use a stronger password (at least 6 characters).',
        'network-request-failed' => 'No connection. Check your internet and try again.',
        _ => e.message ?? e.code,
      };

  @override
  Future<Result<void>> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordReset(email.trim());
      return const Success(null);
    } on FirebaseAuthException catch (e) {
      return Failure(AppFailure(FailureKind.unknown, e.message ?? e.code));
    }
  }

  @override
  Future<Result<void>> changePassword(String current, String next) async {
    try {
      await _auth.changePassword(current, next);
      return const Success(null);
    } on FirebaseAuthException catch (e) {
      return Failure(AppFailure(FailureKind.permission, e.message ?? e.code));
    }
  }

  @override
  Future<void> signOut() async {
    await _google.signOut();
    await _auth.signOut();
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
    }
  }
}

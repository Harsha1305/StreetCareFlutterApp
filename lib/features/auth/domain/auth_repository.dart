import '../../../core/result/result.dart';
import 'app_user.dart';

/// Minimum password length for new accounts and password changes.
const minPasswordLength = 8;

class SignInResult {
  const SignInResult({required this.user, required this.isNewUser});
  final AppUser user;
  final bool isNewUser;
}

abstract interface class AuthRepository {
  Stream<AppUser?> authStateChanges();
  AppUser? get currentUser;
  Future<Result<SignInResult>> signInWithGoogle();
  Future<Result<SignInResult>> signInWithEmail(String email, String password);
  Future<Result<SignInResult>> signUpWithEmail(String name, String email, String password);
  Future<Result<void>> sendPasswordReset(String email);
  Future<Result<void>> changePassword(String current, String next);

  /// True if the account signs in with email and password (Google-only accounts have no password).
  bool get usesPassword;
  Future<void> signOut();

  /// True if the user signed in a few minutes ago. Firebase only deletes an
  /// account after a recent sign-in, so check this before deleting any data.
  bool get signedInRecently;

  Future<Result<void>> deleteAccount();
}

abstract interface class UserRepository {
  Future<AppUser?> getUser(String uid);

  /// Idempotent: creates users/{uid} only if missing (covers the new-user crash path).
  Future<void> createIfMissing(AppUser user, {String organization = ''});

  Future<Map<String, PublicProfile>> publicProfiles(Iterable<String> uids);
  Future<Result<void>> updateUsername(String uid, String username);
  Future<void> deleteUserData(String uid);
}

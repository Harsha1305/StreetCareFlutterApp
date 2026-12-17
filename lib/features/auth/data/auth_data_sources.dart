import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Google account picker. Returns tokens, or null if the user cancelled.
/// One path for Android and iOS (replaces Credential Manager + legacy GoogleSignIn).
class GoogleSignInDS {
  GoogleSignInDS(this._google);
  final GoogleSignIn _google;

  Future<({String? idToken, String? accessToken})?> pickAccount() async {
    final account = await _google.signIn();
    if (account == null) return null;
    final auth = await account.authentication;
    return (idToken: auth.idToken, accessToken: auth.accessToken);
  }

  Future<void> signOut() async {
    try {
      await _google.signOut();
    } catch (_) {}
  }
}

/// Thin wrapper over FirebaseAuth so the repository can be tested with a fake.
class FirebaseAuthDS {
  FirebaseAuthDS(this._auth);
  final FirebaseAuth _auth;

  Stream<User?> authStateChanges() => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signInWithGoogleTokens(String? idToken, String? accessToken) =>
      _auth.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken, accessToken: accessToken));

  Future<UserCredential> signInWithEmail(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  /// Creates the account and sets its display name (the Kotlin app stored the name only in users/{uid}).
  Future<UserCredential> signUpWithEmail(String email, String password, String displayName) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    await cred.user?.updateDisplayName(displayName);
    await cred.user?.reload();
    return cred;
  }

  Future<void> sendPasswordReset(String email) => _auth.sendPasswordResetEmail(email: email);

  Future<void> changePassword(String current, String next) async {
    final u = _auth.currentUser;
    if (u == null || u.email == null) {
      throw FirebaseAuthException(code: 'no-current-user', message: 'Sign in again to change your password.');
    }
    await u.reauthenticateWithCredential(EmailAuthProvider.credential(email: u.email!, password: current));
    await u.updatePassword(next);
  }

  Future<void> signOut() => _auth.signOut();

  bool get hasPasswordProvider =>
      _auth.currentUser?.providerData.any((p) => p.providerId == EmailAuthProvider.PROVIDER_ID) ?? false;

  DateTime? get lastSignInTime => _auth.currentUser?.metadata.lastSignInTime;
  Future<void> deleteCurrentUser() async => _auth.currentUser?.delete();
}

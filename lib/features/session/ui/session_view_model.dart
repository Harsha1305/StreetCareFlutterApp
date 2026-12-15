import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../auth/domain/app_user.dart';
import '../../auth/domain/auth_repository.dart';
import '../../interaction_log/domain/log_repositories.dart';

/// App-wide session (replaces UserSingleton). Observes the repository's auth
/// state, resolves the role from users/{uid}.Type, and is the router's
/// refreshListenable for sign-in redirects.
class SessionViewModel extends ChangeNotifier {
  SessionViewModel(this._auth, this._users, this._drafts) {
    _sub = _auth.authStateChanges().listen(_onAuthChanged);
  }

  final AuthRepository _auth;
  final UserRepository _users;
  final LogDraftRepository _drafts;
  late final StreamSubscription<AppUser?> _sub;

  AppUser? _user;
  bool _isLoading = true;

  AppUser? get user => _user;
  bool get isLoading => _isLoading;
  bool get isSignedIn => _user != null;

  Future<void> _onAuthChanged(AppUser? authUser) async {
    if (authUser?.uid != _user?.uid) {
      // Account switch or sign-out: drop the previous user's in-memory draft.
      _drafts.release();
    }
    if (authUser == null) {
      _user = null;
    } else {
      _user = authUser; // show something right away
      try {
        final stored = await _users.getUser(authUser.uid);
        if (stored != null) {
          _user = authUser.copyWith(
            displayName: stored.displayName.isEmpty ? authUser.displayName : stored.displayName,
            photoUrl: stored.photoUrl ?? authUser.photoUrl,
            role: stored.role,
          );
        }
      } catch (_) {
        // Offline: keep the Auth profile.
      }
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Reloads the profile after an edit.
  Future<void> refreshProfile() => _onAuthChanged(_auth.currentUser);

  /// The draft holds personal data, so it is deleted for this user on sign-out.
  Future<void> signOut() async {
    await _drafts.clear();
    await _auth.signOut();
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

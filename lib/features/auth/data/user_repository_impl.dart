import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/config/app_config.dart';
import '../../../core/firestore_parsing.dart';
import '../../../core/result/result.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

/// Reads and writes `users/{uid}`.
class FirestoreUserDS {
  FirestoreUserDS(this._db);
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> doc(String uid) => _db.collection(AppConfig.users).doc(uid);

  Future<Map<String, dynamic>?> get(String uid) async => (await doc(uid).get()).data();

  Future<bool> exists(String uid) async => (await doc(uid).get()).exists;

  Future<void> set(String uid, Map<String, dynamic> data) => doc(uid).set(data);

  Future<void> update(String uid, Map<String, dynamic> data) => doc(uid).update(data);

  Future<void> delete(String uid) => doc(uid).delete();

  /// whereIn accepts at most 30 ids per query.
  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getMany(List<String> uids) async =>
      (await _db.collection(AppConfig.users).where(FieldPath.documentId, whereIn: uids).get()).docs;
}

class UserRepositoryImpl implements UserRepository {
  UserRepositoryImpl(this._ds);

  final FirestoreUserDS _ds;
  final Map<String, PublicProfile> _cache = {};

  @override
  Future<AppUser?> getUser(String uid) async {
    final d = await _ds.get(uid);
    if (d == null) return null;
    return AppUser(
      uid: uid,
      displayName: asString(d['username']),
      email: asString(d['email']),
      photoUrl: firstOf(d, ['profileImageUrl', 'photoUrl']) as String?,
      role: RoleResolver.fromTypeField(d['Type'] as String?),
    );
  }

  @override
  Future<void> createIfMissing(AppUser user, {String organization = ''}) async {
    if (await _ds.exists(user.uid)) return;
    // Same field names as the Kotlin `Users` class and email sign-up.
    await _ds.set(user.uid, {
      'uid': user.uid,
      'username': user.displayName,
      'email': user.email,
      'dateCreated': FieldValue.serverTimestamp(),
      'deviceType': Platform.isIOS ? 'iOS' : 'Android',
      'isValid': true,
      if (organization.trim().isNotEmpty) 'organization': organization.trim(), // SignUpFragment field
      'role': null,
    });
  }

  @override
  Future<Map<String, PublicProfile>> publicProfiles(Iterable<String> uids) async {
    final missing = uids.where((u) => u.isNotEmpty && !_cache.containsKey(u)).toSet().toList();
    for (var i = 0; i < missing.length; i += 30) {
      final end = i + 30 > missing.length ? missing.length : i + 30;
      try {
        for (final doc in await _ds.getMany(missing.sublist(i, end))) {
          final d = doc.data();
          final name = asString(d['username']);
          _cache[doc.id] = PublicProfile(
            name: name.isEmpty ? 'StreetCare volunteer' : name,
            role: RoleResolver.fromTypeField(d['Type'] as String?),
            photoUrl: d['profileImageUrl'] as String?,
          );
        }
      } catch (_) {
        // Rules may block reading other users; the card then shows a generic name.
      }
    }
    return {for (final u in uids) if (_cache[u] != null) u: _cache[u]!};
  }

  @override
  Future<Result<void>> updateUsername(String uid, String username) async {
    try {
      await _ds.update(uid, {'username': username.trim()});
      _cache.remove(uid);
      return const Success(null);
    } catch (e) {
      return Failure(AppFailure(FailureKind.unknown, e.toString()));
    }
  }

  @override
  Future<void> deleteUserData(String uid) => _ds.delete(uid);
}

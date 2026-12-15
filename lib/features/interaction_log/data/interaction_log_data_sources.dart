import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/config/app_config.dart';

typedef Docs = List<QueryDocumentSnapshot<Map<String, dynamic>>>;

/// Writes one InteractionLog + N HelpRequest documents in one atomic batch.
class FirestoreInteractionLogDS {
  FirestoreInteractionLogDS(this._db);
  final FirebaseFirestore _db;

  static const timeout = Duration(seconds: 15);

  String newLogId() => _db.collection(AppConfig.interactionLogCollection).doc().id;
  String newHelpRequestId() => _db.collection(AppConfig.helpRequestCollection).doc().id;

  /// Offline, a batch never fails: it waits in the local queue. The timeout turns
  /// that into a visible failure (the queued write may still reach the server).
  Future<void> commit({
    required String logId,
    required Map<String, dynamic> log,
    required Map<String, Map<String, dynamic>> helpRequests,
  }) {
    final batch = _db.batch();
    batch.set(_db.collection(AppConfig.interactionLogCollection).doc(logId), log);
    helpRequests.forEach((id, data) => batch.set(_db.collection(AppConfig.helpRequestCollection).doc(id), data));
    return batch.commit().timeout(timeout);
  }
}

/// Reads approved public logs and flags them.
class FirestorePublicLogDS {
  FirestorePublicLogDS(this._db);
  final FirebaseFirestore _db;

  /// Composite index: isPublic ASC, status ASC, startTimestamp DESC.
  Future<Docs> approvedInteractionLogs({required int limit, DocumentSnapshot? startAfter}) async {
    Query<Map<String, dynamic>> q = _db
        .collection(AppConfig.interactionLogCollection)
        .where('isPublic', isEqualTo: true)
        .where('status', isEqualTo: 'approved')
        .orderBy('startTimestamp', descending: true)
        .limit(limit);
    if (startAfter != null) q = q.startAfterDocument(startAfter);
    return (await q.get()).docs;
  }

  /// Legacy collections: approved only, 50 each (same as the Kotlin list today).
  Future<Docs> approvedLegacy(String collection) async =>
      (await _db.collection(collection).where('status', isEqualTo: 'approved').limit(50).get()).docs;

  Future<void> flag(String collection, String id, String uid) =>
      _db.collection(collection).doc(id).update({'isFlagged': true, 'flaggedByUser': uid});
}

/// Reads one user's logs from the 4 collections (merged like VisitDataAdapter.refreshAll).
class FirestoreMyLogDS {
  FirestoreMyLogDS(this._db);
  final FirebaseFirestore _db;

  Future<Docs> byOwner(String collection, String ownerField, String uid) async =>
      (await _db.collection(collection).where(ownerField, isEqualTo: uid).get()).docs;
}

/// The draft holds name, email and phone, so it lives in the Keychain (iOS) or
/// Keystore-backed storage (Android), one entry per user.
class SecureDraftDS {
  SecureDraftDS(this._storage);
  final FlutterSecureStorage _storage;

  static String keyFor(String uid) => 'il_draft_json_$uid';

  Future<String?> read(String uid) => _storage.read(key: keyFor(uid));
  Future<void> write(String uid, String json) => _storage.write(key: keyFor(uid), value: json);
  Future<void> delete(String uid) => _storage.delete(key: keyFor(uid));
}

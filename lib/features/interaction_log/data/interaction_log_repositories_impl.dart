import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/config/app_config.dart';
import '../../../core/result/result.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/interaction_log.dart';
import '../domain/log_repositories.dart';
import '../domain/public_log_card.dart';
import 'dto/help_request_dto.dart';
import 'dto/interaction_log_dto.dart';
import 'dto/log_card_dto.dart';
import 'dto/log_draft_dto.dart';
import 'interaction_log_data_sources.dart';

class InteractionLogRepositoryImpl implements InteractionLogRepository {
  InteractionLogRepositoryImpl(this._ds);
  final FirestoreInteractionLogDS _ds;

  @override
  SubmissionIds newIds() => SubmissionIds(_ds.newLogId(), _ds.newHelpRequestId);

  @override
  Future<Result<String>> submit(
    InteractionLog log,
    String uid, {
    required SubmissionIds ids,
    UserRole role = UserRole.accountHolder,
  }) async {
    final status = AppConfig.autoApproveLeaderLogs && role.canAutoApprove ? 'approved' : 'pending';
    final people = log.wantsPerPersonDetails == true ? log.people : const <PersonInteraction>[];
    final logId = ids.logId;
    final hrIds = ids.helpRequestIds(people.length);
    try {
      await _ds.commit(
        logId: logId,
        log: InteractionLogDto.toFirestore(log, uid: uid, status: status, helpRequestIds: hrIds),
        helpRequests: {
          for (var i = 0; i < people.length; i++)
            hrIds[i]: HelpRequestDto.toFirestore(people[i], logId: logId, log: log, status: status),
        },
      );
      return Success(logId);
    } on TimeoutException {
      return const Failure(AppFailure(FailureKind.timeout));
    } on FirebaseException catch (e) {
      return Failure(AppFailure(
        e.code == 'permission-denied' ? FailureKind.permission : FailureKind.network,
        e.message,
      ));
    } catch (e) {
      return Failure(AppFailure(FailureKind.unknown, e.toString()));
    }
  }
}

/// Keeps the in-progress draft in memory for the open flow and in secure
/// storage under the signed-in user's uid.
class LogDraftRepositoryImpl implements LogDraftRepository {
  LogDraftRepositoryImpl(this._ds, this._currentUid);

  final SecureDraftDS _ds;
  final String? Function() _currentUid;
  final _controller = StreamController<InteractionLogDraft?>.broadcast();

  InteractionLogDraft? _current;
  String? _owner; // uid the in-memory draft belongs to

  @override
  InteractionLogDraft? get current => _owner != null && _owner == _currentUid() ? _current : null;

  @override
  Stream<InteractionLogDraft?> watch() => _controller.stream;

  void _set(InteractionLogDraft? d) {
    _current = d;
    _owner = d == null ? null : _currentUid();
    _controller.add(d);
  }

  @override
  Future<bool> hasSaved() async {
    final uid = _currentUid();
    if (uid == null) return false;
    return (await _ds.read(uid))?.isNotEmpty ?? false;
  }

  @override
  Future<InteractionLogDraft?> load() async {
    final uid = _currentUid();
    if (uid == null) return null;
    final raw = await _ds.read(uid);
    if (raw == null || raw.isEmpty) return null;
    try {
      final draft = LogDraftDto.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      if (draft == null) {
        await _ds.delete(uid); // old format
        return null;
      }
      _set(draft);
      return draft;
    } catch (_) {
      await _ds.delete(uid); // corrupt
      return null;
    }
  }

  @override
  void put(InteractionLogDraft draft) => _set(draft);

  @override
  Future<void> save() async {
    final uid = _currentUid();
    final d = current;
    if (uid == null || d == null || d.isPristine) return;
    await _ds.write(uid, jsonEncode(LogDraftDto.toJson(d.copyWith(updatedAt: DateTime.now()))));
  }

  @override
  Future<void> clear() async {
    final uid = _currentUid();
    _set(null);
    if (uid != null) await _ds.delete(uid);
  }

  @override
  void release() => _set(null);
}

class PublicLogRepositoryImpl implements PublicLogRepository {
  PublicLogRepositoryImpl(this._ds, this._users);

  final FirestorePublicLogDS _ds;
  final UserRepository _users;

  @override
  Future<Result<PagedResult<PublicLogCard>>> approvedLogs({int limit = 20, Object? cursor}) async {
    try {
      var docs = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
      try {
        docs = await _ds.approvedInteractionLogs(
          limit: limit,
          startAfter: cursor is DocumentSnapshot ? cursor : null,
        );
      } on FirebaseException catch (e) {
        // Page 1 still shows the legacy logs (e.g. while the composite index is missing).
        if (cursor != null) rethrow;
        debugPrint('InteractionLog query failed (${e.code}): ${e.message}');
      }
      final cards = docs.map(LogCardDto.fromInteractionLog).toList();
      if (cursor == null) cards.addAll(await _legacy());
      cards
        ..removeWhere((c) => c.isFlagged || !c.isPublic)
        ..sort(PublicLogCard.newestFirst);
      final profiles = await _users.publicProfiles(cards.map((c) => c.authorId));
      return Success(PagedResult(
        cards.map((c) => c.withAuthor(profiles[c.authorId])).toList(),
        cursor: docs.isEmpty ? cursor : docs.last,
        hasMore: docs.length == limit,
      ));
    } on FirebaseException catch (e) {
      return Failure(AppFailure(FailureKind.network, e.message));
    } catch (e) {
      // e.g. a malformed document: return a failure instead of leaving the screen loading forever.
      return Failure(AppFailure(FailureKind.unknown, e.toString()));
    }
  }

  Future<List<PublicLogCard>> _legacy() async {
    final out = <PublicLogCard>[];
    try {
      out.addAll((await _ds.approvedLegacy(AppConfig.visitLogWebProd)).map(LogCardDto.fromWebProd));
    } catch (_) {}
    try {
      out.addAll((await _ds.approvedLegacy(AppConfig.visitLogBookNew)).map(LogCardDto.fromBookNew));
    } catch (_) {}
    return out;
  }

  @override
  Future<Result<void>> flag(PublicLogCard card, String uid) async {
    final collection = switch (card.source) {
      LogSource.interactionLog => AppConfig.interactionLogCollection,
      LogSource.visitLogWebProd => AppConfig.visitLogWebProd,
      LogSource.visitLogBookNew => AppConfig.visitLogBookNew,
      LogSource.visitLogBook => AppConfig.visitLogBook,
    };
    try {
      await _ds.flag(collection, card.id, uid);
      return const Success(null);
    } on FirebaseException catch (e) {
      return Failure(AppFailure(FailureKind.permission, e.message));
    } catch (e) {
      return Failure(AppFailure(FailureKind.unknown, e.toString()));
    }
  }
}

class MyLogRepositoryImpl implements MyLogRepository {
  MyLogRepositoryImpl(this._ds);
  final FirestoreMyLogDS _ds;

  @override
  Future<Result<List<PublicLogCard>>> myLogs(String uid) async {
    try {
      final r = await Future.wait([
        _ds.byOwner(AppConfig.interactionLogCollection, 'userId', uid).then((d) => d.map(LogCardDto.fromInteractionLog)),
        _legacy(AppConfig.visitLogWebProd, uid, LogCardDto.fromWebProd),
        _legacy(AppConfig.visitLogBookNew, uid, LogCardDto.fromBookNew),
        _legacy(AppConfig.visitLogBook, uid, LogCardDto.fromBookOld),
      ]);
      return Success(r.expand((cards) => cards).toList()..sort(PublicLogCard.newestFirst));
    } on FirebaseException catch (e) {
      return Failure(AppFailure(FailureKind.network, e.message));
    } catch (e) {
      return Failure(AppFailure(FailureKind.unknown, e.toString()));
    }
  }

  /// Legacy collections are optional, as on the public list: one that fails
  /// (rules, a malformed document) is skipped instead of hiding every log.
  Future<Iterable<PublicLogCard>> _legacy(
    String collection,
    String uid,
    PublicLogCard Function(QueryDocumentSnapshot<Map<String, dynamic>>) toCard,
  ) async {
    try {
      return (await _ds.byOwner(collection, 'uid', uid)).map(toCard).toList();
    } catch (e) {
      debugPrint('My logs: skipped $collection ($e)');
      return const [];
    }
  }

  /// Live query, as today. «proposed» later: stored counters on users/{uid}.
  @override
  Future<Result<ImpactStats>> impact(String uid) async {
    final r = await myLogs(uid);
    return switch (r) {
      Success(:final value) => Success(ImpactStats(
          peopleHelped: value.fold(0, (s, c) => s + c.peopleHelped),
          totalOutreaches: value.length,
          itemsDonated: value.fold(0, (s, c) => s + c.itemsDonated),
        )),
      Failure(:final failure) => Failure(failure),
    };
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/config/app_config.dart';
import '../../../core/firestore_parsing.dart';
import '../../../core/result/result.dart';
import '../domain/community.dart';

typedef _Docs = List<QueryDocumentSnapshot<Map<String, dynamic>>>;

/// All Community reads. Queries match Queries.kt in the Kotlin app.
class FirestoreCommunityDS {
  FirestoreCommunityDS(this._db);
  final FirebaseFirestore _db;

  Future<_Docs> upcomingEvents(int limit) async => (await _db
          .collection(AppConfig.outreachCollection)
          .where('status', isEqualTo: 'approved')
          .where('eventDate', isGreaterThanOrEqualTo: Timestamp.now())
          .orderBy('eventDate')
          .limit(limit)
          .get())
      .docs;

  Future<_Docs> recentHelpRequests(int limit) async => (await _db
          .collection(AppConfig.helpRequests)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get())
      .docs;

  Future<Map<String, dynamic>?> stats() async => (await _db.doc(AppConfig.communityStatsDoc).get()).data();

  Future<_Docs> activity(int limit) async =>
      (await _db.collection(AppConfig.activity).orderBy('at', descending: true).limit(limit).get()).docs;
}

Future<Result<T>> _guard<T>(Future<T> Function() body) async {
  try {
    return Success(await body());
  } on FirebaseException catch (e) {
    return Failure(AppFailure(
      e.code == 'permission-denied' ? FailureKind.permission : FailureKind.network,
      e.message,
    ));
  } catch (e) {
    return Failure(AppFailure(FailureKind.unknown, e.toString()));
  }
}

Map<String, dynamic> _location(Map<String, dynamic> d) =>
    d['location'] is Map ? Map<String, dynamic>.from(d['location'] as Map) : const {};

class EventRepositoryImpl implements EventRepository {
  EventRepositoryImpl(this._ds);
  final FirestoreCommunityDS _ds;

  @override
  Future<Result<List<OutreachEvent>>> upcoming({int limit = 20}) => _guard(() async {
        final docs = await _ds.upcomingEvents(limit);
        return [
          for (final doc in docs)
            if (!asBool(doc.data()['isFlagged']))
              () {
                final d = doc.data();
                final loc = _location(d);
                return OutreachEvent(
                  id: doc.id,
                  title: asString(d['title']),
                  start: asDate(firstOf(d, const ['eventStartTime', 'eventDate'])),
                  end: asDate(d['eventEndTime']),
                  city: asString(loc['city']),
                  state: asString(loc['state']),
                  helpType: asString(d['helpType']),
                  totalSlots: asInt(d['totalSlots']),
                  participantCount: d['participants'] is List ? (d['participants'] as List).length : 0,
                );
              }(),
        ];
      });
}

class HelpRequestRepositoryImpl implements HelpRequestRepository {
  HelpRequestRepositoryImpl(this._ds);
  final FirestoreCommunityDS _ds;

  @override
  Future<Result<List<CommunityHelpRequest>>> recent({int limit = 20}) => _guard(() async {
        final docs = await _ds.recentHelpRequests(limit);
        return [
          for (final doc in docs)
            () {
              final d = doc.data();
              final loc = _location(d);
              return CommunityHelpRequest(
                id: doc.id,
                title: asString(d['title']),
                description: asString(d['description']),
                city: asString(loc['city']),
                state: asString(firstOf(loc, const ['stateAbbv', 'state'])),
                skills: asStringList(d['skills']),
                status: asString(d['status']),
                createdAt: asDate(d['createdAt']),
              );
            }(),
        ];
      });
}

class CommunityStatsRepositoryImpl implements CommunityStatsRepository {
  CommunityStatsRepositoryImpl(this._ds);
  final FirestoreCommunityDS _ds;

  @override
  Future<Result<CommunityStats?>> global() => _guard(() async {
        final d = await _ds.stats();
        if (d == null) return null;
        return CommunityStats(
          volunteers: asInt(d['volunteers']),
          outreaches: asInt(d['outreaches']),
          peopleHelped: asInt(d['peopleHelped']),
        );
      });

  @override
  Future<Result<List<ActivityItem>>> recentActivity({int limit = 10}) => _guard(() async {
        final docs = await _ds.activity(limit);
        return [for (final doc in docs) ActivityItem(text: asString(doc.data()['text']), at: asDate(doc.data()['at']))];
      });
}

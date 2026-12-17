import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:streetcare/core/result/result.dart';
import 'package:streetcare/features/auth/domain/app_user.dart';
import 'package:streetcare/features/auth/domain/auth_repository.dart';
import 'package:streetcare/features/interaction_log/domain/interaction_log.dart';
import 'package:streetcare/features/interaction_log/domain/log_repositories.dart';
import 'package:streetcare/features/interaction_log/domain/public_log_card.dart';
import 'package:streetcare/features/profile/profile_view_models.dart';
import 'package:streetcare/features/session/ui/session_view_model.dart';

class _Auth implements AuthRepository {
  final changes = StreamController<AppUser?>.broadcast();
  bool recent = true;
  int deleteCalls = 0;

  @override
  Stream<AppUser?> authStateChanges() => changes.stream;
  @override
  bool get signedInRecently => recent;
  @override
  Future<Result<void>> deleteAccount() async {
    deleteCalls++;
    return const Success(null);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Users implements UserRepository {
  int deleteCalls = 0;
  @override
  Future<AppUser?> getUser(String uid) async => null;
  @override
  Future<void> deleteUserData(String uid) async => deleteCalls++;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Drafts implements LogDraftRepository {
  @override
  void release() {}
  @override
  Future<void> clear() async {}
  @override
  InteractionLogDraft? get current => null;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _MyLogs implements MyLogRepository {
  final calls = <String, Completer<Result<ImpactStats>>>{};
  @override
  Future<Result<ImpactStats>> impact(String uid) => (calls[uid] = Completer()).future;
  @override
  Future<Result<List<PublicLogCard>>> myLogs(String uid) => throw UnimplementedError();
}

AppUser _user(String uid) => AppUser(uid: uid, displayName: uid, email: '$uid@x.com');

void main() {
  late _Auth auth;
  late _Users users;
  late _MyLogs logs;
  late SessionViewModel session;
  late ProfileViewModel vm;

  setUp(() async {
    auth = _Auth();
    users = _Users();
    logs = _MyLogs();
    session = SessionViewModel(auth, users, _Drafts());
    vm = ProfileViewModel(session, users, logs, auth, _Drafts());
    auth.changes.add(_user('a'));
    await pumpEventQueue();
  });

  test('impact loads for the signed-in user', () async {
    logs.calls['a']!.complete(const Success(ImpactStats(peopleHelped: 3)));
    await pumpEventQueue();
    expect(vm.state.impact?.peopleHelped, 3);
  });

  test('switching account clears the old numbers and ignores the old response', () async {
    auth.changes.add(_user('b'));
    await pumpEventQueue();
    expect(vm.state.impact, isNull);
    logs.calls['a']!.complete(const Success(ImpactStats(peopleHelped: 99)));
    logs.calls['b']!.complete(const Success(ImpactStats(peopleHelped: 1)));
    await pumpEventQueue();
    expect(vm.state.impact?.peopleHelped, 1);
  });

  test('a failed impact load is reported', () async {
    logs.calls['a']!.complete(const Failure(AppFailure(FailureKind.network)));
    await pumpEventQueue();
    expect(vm.state.impactFailed, isTrue);
  });

  test('delete without a recent sign-in deletes nothing', () async {
    auth.recent = false;
    final error = await vm.deleteAccount();
    expect(error, contains('sign in again'));
    expect(users.deleteCalls, 0);
    expect(auth.deleteCalls, 0);
    expect(vm.state.isBusy, isFalse);
  });

  test('delete with a recent sign-in deletes the profile and the account', () async {
    final error = await vm.deleteAccount();
    expect(error, isNull);
    expect(users.deleteCalls, 1);
    expect(auth.deleteCalls, 1);
  });
}

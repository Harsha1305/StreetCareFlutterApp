import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:streetcare/core/result/result.dart';
import 'package:streetcare/features/auth/domain/app_user.dart';
import 'package:streetcare/features/auth/domain/auth_repository.dart';
import 'package:streetcare/features/interaction_log/domain/interaction_log.dart';
import 'package:streetcare/features/interaction_log/domain/log_repositories.dart';
import 'package:streetcare/features/profile/profile_view_models.dart';
import 'package:streetcare/features/session/ui/session_view_model.dart';

class _Auth implements AuthRepository {
  final changes = StreamController<AppUser?>.broadcast();
  Result<void> changeResult = const Success(null);
  int changeCalls = 0;

  @override
  Stream<AppUser?> authStateChanges() => changes.stream;
  @override
  AppUser? get currentUser => null;
  @override
  bool get usesPassword => true;
  @override
  Future<Result<void>> changePassword(String current, String next) async {
    changeCalls++;
    return changeResult;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Users implements UserRepository {
  final saved = <String>[];
  @override
  Future<AppUser?> getUser(String uid) async => null;
  @override
  Future<Result<void>> updateUsername(String uid, String username) async {
    saved.add(username);
    return const Success(null);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Drafts implements LogDraftRepository {
  @override
  void release() {}
  @override
  InteractionLogDraft? get current => null;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  group('edit profile', () {
    late _Users users;
    late EditProfileViewModel vm;

    setUp(() async {
      final auth = _Auth();
      users = _Users();
      final session = SessionViewModel(auth, users, _Drafts());
      vm = EditProfileViewModel(session, users);
      auth.changes.add(const AppUser(uid: 'u', displayName: 'Ana', email: 'a@x.com'));
      await pumpEventQueue();
    });

    test('a too-short name is refused', () async {
      expect(await vm.save(' A '), isFalse);
      expect(vm.state.error, isNotNull);
      expect(users.saved, isEmpty);
    });

    test('an unchanged name is not written again', () async {
      expect(await vm.save(' Ana '), isTrue);
      expect(users.saved, isEmpty);
    });

    test('a new name is trimmed and saved', () async {
      expect(await vm.save('  Ana Lopez '), isTrue);
      expect(users.saved, ['Ana Lopez']);
    });
  });

  group('change password', () {
    test('input is checked before calling Firebase', () {
      String? v(String c, String n, String k) => ChangePasswordViewModel.validate(current: c, next: n, confirm: k);
      expect(v('', 'longenough', 'longenough'), contains('current'));
      expect(v('old', 'short', 'short'), contains('8'));
      expect(v('old', 'longenough', 'different1'), contains("don't match"));
      expect(v('samesame1', 'samesame1', 'samesame1'), contains('different'));
      expect(v('old', 'longenough', 'longenough'), isNull);
    });

    test('a Firebase error is shown and busy is cleared', () async {
      final auth = _Auth()..changeResult = const Failure(AppFailure(FailureKind.permission, 'Wrong'));
      final vm = ChangePasswordViewModel(auth);
      expect(await vm.submit(current: 'old', next: 'longenough', confirm: 'longenough'), isFalse);
      expect(vm.state.error, 'Wrong');
      expect(vm.state.isBusy, isFalse);
    });
  });
}

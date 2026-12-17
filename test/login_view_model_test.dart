import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:streetcare/core/result/result.dart';
import 'package:streetcare/features/auth/domain/app_user.dart';
import 'package:streetcare/features/auth/domain/auth_repository.dart';
import 'package:streetcare/features/auth/ui/login_view_model.dart';

class _Auth implements AuthRepository {
  int signIns = 0;
  int resets = 0;
  Completer<Result<SignInResult>> pending = Completer();

  @override
  Future<Result<SignInResult>> signInWithEmail(String email, String password) {
    signIns++;
    return pending.future;
  }

  @override
  Future<Result<SignInResult>> signInWithGoogle() async => const Failure(AppFailure(FailureKind.cancelled));

  @override
  Future<Result<void>> sendPasswordReset(String email) async {
    resets++;
    return const Success(null);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Users implements UserRepository {
  @override
  Future<void> createIfMissing(AppUser user, {String organization = ''}) async {}
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  test('empty email or password is refused before calling Firebase', () async {
    final auth = _Auth();
    final vm = LoginViewModel(auth, _Users());
    expect(await vm.signInWithEmail('', 'x'), isFalse);
    expect(await vm.signInWithEmail('a@b.co', ''), isFalse);
    expect(auth.signIns, 0);
    expect(vm.state.error, isNotNull);
  });

  test('a double tap signs in once', () async {
    final auth = _Auth();
    final vm = LoginViewModel(auth, _Users());
    final first = vm.signInWithEmail('a@b.co', 'secret1');
    expect(await vm.signInWithEmail('a@b.co', 'secret1'), isFalse);
    auth.pending.complete(const Success(
      SignInResult(user: AppUser(uid: 'u', displayName: 'A', email: 'a@b.co'), isNewUser: false),
    ));
    expect(await first, isTrue);
    expect(auth.signIns, 1);
  });

  test('sign-up needs a password of at least 8 characters', () async {
    final vm = LoginViewModel(_Auth(), _Users());
    expect(await vm.signUpWithEmail(name: 'Ana', email: 'a@b.co', password: '1234567'), isFalse);
    expect(vm.state.error, contains('8 characters'));
  });

  test('closing the Google picker shows no error', () async {
    final vm = LoginViewModel(_Auth(), _Users());
    expect(await vm.signInWithGoogle(), isFalse);
    expect(vm.state.error, isNull);
  });

  test('password reset needs a valid email and does not reveal accounts', () async {
    final auth = _Auth();
    final vm = LoginViewModel(auth, _Users());
    await vm.sendPasswordReset('not-an-email');
    expect(auth.resets, 0);
    await vm.sendPasswordReset('a@b.co');
    expect(auth.resets, 1);
    expect(vm.state.info, contains('If an account exists'));
  });
}

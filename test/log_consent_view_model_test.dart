import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:streetcare/core/result/result.dart';
import 'package:streetcare/features/auth/domain/app_user.dart';
import 'package:streetcare/features/interaction_log/domain/interaction_log.dart';
import 'package:streetcare/features/interaction_log/domain/log_repositories.dart';
import 'package:streetcare/features/interaction_log/ui/consent/log_consent_view_model.dart';

class _Drafts implements LogDraftRepository {
  _Drafts(this.current);
  final _changes = StreamController<InteractionLogDraft?>.broadcast();
  bool storageBroken = false;

  @override
  InteractionLogDraft? current;
  @override
  Stream<InteractionLogDraft?> watch() => _changes.stream;
  @override
  void put(InteractionLogDraft draft) => _changes.add(current = draft);
  @override
  Future<void> save() async {
    if (storageBroken) throw Exception('storage');
  }

  @override
  Future<void> clear() async {
    if (storageBroken) throw Exception('storage');
    current = null;
  }

  @override
  Future<bool> hasSaved() async => false;
  @override
  Future<InteractionLogDraft?> load() async => current;
  @override
  void release() => current = null;
}

class _Logs implements InteractionLogRepository {
  final results = <Result<String>>[];
  final usedLogIds = <String>[];
  int idCount = 0;

  @override
  SubmissionIds newIds() => SubmissionIds('log${idCount++}', () => 'hr${idCount++}');

  @override
  Future<Result<String>> submit(InteractionLog log, String uid,
      {required SubmissionIds ids, UserRole role = UserRole.accountHolder}) async {
    usedLogIds.add(ids.logId);
    return results.removeAt(0);
  }
}

const _user = AppUser(uid: 'u', displayName: 'U', email: 'u@x.com');
const _draft = InteractionLogDraft(log: InteractionLog(), isPristine: false);

void main() {
  test('a timeout counts as queued: done, and the draft is cleared', () async {
    final drafts = _Drafts(_draft);
    final logs = _Logs()..results.add(const Failure(AppFailure(FailureKind.timeout)));
    final vm = LogConsentViewModel(drafts, logs, () => _user);

    final r = await vm.submit();
    expect(r, isA<Submitted>().having((s) => s.queued, 'queued', isTrue).having((s) => s.logId, 'logId', 'log0'));
    expect(drafts.current, isNull);
    expect(vm.state.error, isNull);
    vm.dispose();
  });

  test('a retry after a network failure reuses the same log id', () async {
    final logs = _Logs()
      ..results.addAll([const Failure(AppFailure(FailureKind.network)), const Success('log0')]);
    final vm = LogConsentViewModel(_Drafts(_draft), logs, () => _user);

    expect(await vm.submit(), isA<SubmitFailed>());
    expect(await vm.submit(), isA<Submitted>().having((s) => s.queued, 'queued', isFalse));
    expect(logs.usedLogIds, ['log0', 'log0']);
    vm.dispose();
  });

  test('help-request ids stay the same on retry and grow when people are added', () {
    var n = 0;
    final ids = SubmissionIds('log', () => 'hr${n++}');
    expect(ids.helpRequestIds(2), ['hr0', 'hr1']);
    expect(ids.helpRequestIds(2), ['hr0', 'hr1']);
    expect(ids.helpRequestIds(3), ['hr0', 'hr1', 'hr2']);
  });

  test('a storage error after a successful submit still reports success', () async {
    final drafts = _Drafts(_draft)..storageBroken = true;
    final logs = _Logs()..results.add(const Success('log0'));
    final vm = LogConsentViewModel(drafts, logs, () => _user);
    expect(await vm.submit(), isA<Submitted>());
    expect(vm.state.isSubmitting, isFalse);
    vm.dispose();
  });

  test('a storage error after a failed submit does not leave the screen busy', () async {
    final drafts = _Drafts(_draft)..storageBroken = true;
    final logs = _Logs()..results.add(const Failure(AppFailure(FailureKind.network)));
    final vm = LogConsentViewModel(drafts, logs, () => _user);
    expect(await vm.submit(), isA<SubmitFailed>());
    expect(vm.state.isSubmitting, isFalse);
    expect(vm.state.error, LogConsentViewModel.failureMessage);
    vm.dispose();
  });
}

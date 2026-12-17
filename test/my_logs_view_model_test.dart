import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:streetcare/core/result/result.dart';
import 'package:streetcare/features/auth/domain/app_user.dart';
import 'package:streetcare/features/interaction_log/domain/log_repositories.dart';
import 'package:streetcare/features/interaction_log/domain/public_log_card.dart';
import 'package:streetcare/features/interaction_log/ui/my_logs/my_logs_view_model.dart';

class _FakeRepo implements MyLogRepository {
  final calls = <Completer<Result<List<PublicLogCard>>>>[];

  @override
  Future<Result<List<PublicLogCard>>> myLogs(String uid) {
    final c = Completer<Result<List<PublicLogCard>>>();
    calls.add(c);
    return c.future;
  }

  @override
  Future<Result<ImpactStats>> impact(String uid) => throw UnimplementedError();
}

PublicLogCard _card(String id) =>
    PublicLogCard(id: id, source: LogSource.interactionLog, authorId: 'u1', date: DateTime(2026));

void main() {
  test('cards get the user name, or a fallback when it is empty', () async {
    final repo = _FakeRepo();
    final vm = MyLogsViewModel(repo, () => const AppUser(uid: 'u1', displayName: '', email: 'u@x.com'));
    final f = vm.load();
    repo.calls[0].complete(Success([_card('a')]));
    await f;
    expect(vm.state.items.single.authorName, 'StreetCare volunteer');
  });

  test('an older load does not overwrite a newer one', () async {
    final repo = _FakeRepo();
    final vm = MyLogsViewModel(repo, () => const AppUser(uid: 'u1', displayName: 'Ana', email: 'u@x.com'));
    final first = vm.load();
    final second = vm.load();
    repo.calls[1].complete(Success([_card('new')]));
    await second;
    repo.calls[0].complete(Success([_card('old')]));
    await first;
    expect(vm.state.items.map((c) => c.id), ['new']);
    expect(vm.state.items.single.authorName, 'Ana');
  });
}

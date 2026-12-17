import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:streetcare/core/result/result.dart';
import 'package:streetcare/features/auth/domain/app_user.dart';
import 'package:streetcare/features/interaction_log/domain/log_repositories.dart';
import 'package:streetcare/features/interaction_log/domain/public_log_card.dart';
import 'package:streetcare/features/interaction_log/ui/public_logs/public_logs_view_model.dart';

class _FakeRepo implements PublicLogRepository {
  final pages = <Completer<Result<PagedResult<PublicLogCard>>>>[];
  int pageCalls = 0;
  Result<void> flagResult = const Success(null);

  @override
  Future<Result<PagedResult<PublicLogCard>>> approvedLogs({int limit = 20, Object? cursor}) {
    pageCalls++;
    final c = Completer<Result<PagedResult<PublicLogCard>>>();
    pages.add(c);
    return c.future;
  }

  @override
  Future<Result<void>> flag(PublicLogCard card, String uid) async => flagResult;
}

PublicLogCard _card(String id, int day) =>
    PublicLogCard(id: id, source: LogSource.interactionLog, authorId: 'a', date: DateTime(2026, 1, day));

Result<PagedResult<PublicLogCard>> _page(List<PublicLogCard> items, {bool hasMore = true}) =>
    Success(PagedResult(items, cursor: items.isEmpty ? null : items.last.id, hasMore: hasMore));

void main() {
  const user = AppUser(uid: 'u1', displayName: 'U', email: 'u@x.com');

  test('next page is merged newest first', () async {
    final repo = _FakeRepo();
    final vm = PublicLogsViewModel(repo, () => user);
    final f = vm.load();
    repo.pages[0].complete(_page([_card('new1', 20), _card('legacy', 1)]));
    await f;
    final m = vm.loadMore();
    repo.pages[1].complete(_page([_card('new2', 10)]));
    await m;
    expect(vm.state.items.map((c) => c.id), ['new1', 'new2', 'legacy']);
  });

  test('a page from before a refresh is dropped', () async {
    final repo = _FakeRepo();
    final vm = PublicLogsViewModel(repo, () => user);
    final f = vm.load();
    repo.pages[0].complete(_page([_card('a', 5)]));
    await f;
    final more = vm.loadMore();
    final refresh = vm.load();
    repo.pages[1].complete(_page([_card('stale', 4)]));
    repo.pages[2].complete(_page([_card('fresh', 6)]));
    await Future.wait([more, refresh]);
    expect(vm.state.items.map((c) => c.id), ['fresh']);
  });

  test('a failed next page is not retried by scrolling, only by retry', () async {
    final repo = _FakeRepo();
    final vm = PublicLogsViewModel(repo, () => user);
    final f = vm.load();
    repo.pages[0].complete(_page([_card('a', 5)]));
    await f;
    final m = vm.loadMore();
    repo.pages[1].complete(const Failure(AppFailure(FailureKind.network)));
    await m;
    expect(vm.state.loadMoreFailed, isTrue);
    vm.loadMore();
    expect(repo.pageCalls, 2);
    vm.loadMore(retry: true);
    expect(repo.pageCalls, 3);
  });

  test('a flagged log is removed from the list', () async {
    final repo = _FakeRepo();
    final vm = PublicLogsViewModel(repo, () => user);
    final f = vm.load();
    repo.pages[0].complete(_page([_card('a', 5), _card('b', 4)]));
    await f;
    await vm.flag(vm.state.items.first);
    expect(vm.state.items.map((c) => c.id), ['b']);
  });
}

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:streetcare/core/result/result.dart';
import 'package:streetcare/features/community/domain/community.dart';
import 'package:streetcare/features/community/ui/community_view_model.dart';

const _fail = AppFailure(FailureKind.network);

class _Fake implements EventRepository, HelpRequestRepository, CommunityStatsRepository {
  final eventCalls = <Completer<Result<List<OutreachEvent>>>>[];
  Result<List<CommunityHelpRequest>> requestsResult = const Success([]);

  @override
  Future<Result<List<OutreachEvent>>> upcoming({int limit = 20}) {
    final c = Completer<Result<List<OutreachEvent>>>();
    eventCalls.add(c);
    return c.future;
  }

  @override
  Future<Result<List<CommunityHelpRequest>>> recent({int limit = 20}) async => requestsResult;

  @override
  Future<Result<CommunityStats?>> global() async => const Success(null);

  @override
  Future<Result<List<ActivityItem>>> recentActivity({int limit = 10}) async => const Success([]);
}

void main() {
  test('a failed list keeps its old items and only that list is marked failed', () async {
    final f = _Fake();
    final vm = CommunityViewModel(f, f, f);
    var load = vm.load();
    f.eventCalls[0].complete(const Success([OutreachEvent(id: 'e1', title: 'Walk')]));
    await load;

    f.requestsResult = const Failure(_fail);
    load = vm.load();
    f.eventCalls[1].complete(const Failure(_fail));
    await load;

    expect(vm.state.events.single.id, 'e1');
    expect(vm.state.eventsFailed, isTrue);
    expect(vm.state.requestsFailed, isTrue);
    expect(vm.state.isLoading, isFalse);
  });

  test('an older load does not overwrite a newer one', () async {
    final f = _Fake();
    final vm = CommunityViewModel(f, f, f);
    final first = vm.load();
    final second = vm.load();
    f.eventCalls[1].complete(const Success([OutreachEvent(id: 'new', title: 'New')]));
    await second;
    f.eventCalls[0].complete(const Success([OutreachEvent(id: 'old', title: 'Old')]));
    await first;
    expect(vm.state.events.single.id, 'new');
  });

  test('switching tab keeps the data and error flags', () async {
    final f = _Fake()..requestsResult = const Failure(_fail);
    final vm = CommunityViewModel(f, f, f);
    final load = vm.load();
    f.eventCalls[0].complete(const Success([OutreachEvent(id: 'e1', title: 'Walk')]));
    await load;
    vm.selectTab(CommunityTab.needHelp);
    expect(vm.state.tab, CommunityTab.needHelp);
    expect(vm.state.requestsFailed, isTrue);
    expect(vm.state.events, hasLength(1));
  });
}

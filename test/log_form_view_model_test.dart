import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:streetcare/core/feature_flags/feature_flag_repository.dart';
import 'package:streetcare/features/interaction_log/domain/interaction_log.dart';
import 'package:streetcare/features/interaction_log/domain/log_nav.dart';
import 'package:streetcare/features/interaction_log/domain/log_repositories.dart';
import 'package:streetcare/features/interaction_log/domain/log_step.dart';
import 'package:streetcare/features/interaction_log/ui/log_form/log_form_view_model.dart';

/// In-memory draft store whose save() waits until [finishSave] is called.
class _Drafts implements LogDraftRepository {
  final _changes = StreamController<InteractionLogDraft?>.broadcast();
  Completer<void>? pendingSave;
  int saves = 0;

  @override
  InteractionLogDraft? current;

  @override
  Stream<InteractionLogDraft?> watch() => _changes.stream;
  @override
  void put(InteractionLogDraft draft) => _changes.add(current = draft);
  @override
  Future<void> save() {
    saves++;
    return (pendingSave = Completer()).future;
  }

  void finishSave() => pendingSave?.complete();

  @override
  Future<bool> hasSaved() async => false;
  @override
  Future<InteractionLogDraft?> load() async => current;
  @override
  Future<void> clear() async => current = null;
  @override
  void release() => current = null;
}

class _Flags implements FeatureFlagRepository {
  @override
  bool get clearFormOnWorkflowExit => false;
  @override
  bool get showILDraftResumeDialog => true;
  @override
  Future<void> refresh() async {}
}

void main() {
  test('a second tap while the first move is saving is ignored', () async {
    final drafts = _Drafts()..current = const InteractionLogDraft(log: InteractionLog(), step: LogStep.contact);
    final vm = LogFormViewModel(drafts, _Flags(), () => null);

    final first = vm.skip(); // Q2 -> Q3, save pending
    expect(vm.state.isBusy, isTrue);
    expect(await vm.skip(), isA<StayOnStep>());
    expect(await vm.previous(), isA<StayOnStep>());
    expect(await vm.goToStep(LogStep.people), isA<StayOnStep>());

    drafts.finishSave();
    final nav = await first;
    expect(nav, isA<ShowStep>().having((s) => s.step, 'step', LogStep.location));
    expect(drafts.current!.step, LogStep.location);
    expect(drafts.saves, 1);
    vm.dispose();
  });

  test('after the save finishes the form moves again', () async {
    final drafts = _Drafts()..current = const InteractionLogDraft(log: InteractionLog(), step: LogStep.contact);
    final vm = LogFormViewModel(drafts, _Flags(), () => null);
    final first = vm.skip();
    drafts.finishSave();
    await first;
    final second = vm.skip();
    drafts.finishSave();
    expect(await second, isA<ShowStep>().having((s) => s.step, 'step', LogStep.support));
    vm.dispose();
  });
}

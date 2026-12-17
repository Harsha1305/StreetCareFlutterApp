import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:streetcare/features/interaction_log/domain/interaction_log.dart';
import 'package:streetcare/features/interaction_log/domain/log_nav.dart';
import 'package:streetcare/features/interaction_log/domain/log_repositories.dart';
import 'package:streetcare/features/interaction_log/ui/people/people_list_view_model.dart';
import 'package:streetcare/features/interaction_log/ui/people/person_interaction_view_model.dart';

class _Drafts implements LogDraftRepository {
  _Drafts(this.current);
  final _changes = StreamController<InteractionLogDraft?>.broadcast();
  Completer<void> pendingSave = Completer();
  bool failSave = false;

  @override
  InteractionLogDraft? current;
  @override
  Stream<InteractionLogDraft?> watch() => _changes.stream;
  @override
  void put(InteractionLogDraft draft) => _changes.add(current = draft);
  @override
  Future<void> save() => failSave ? Future.error(Exception('storage')) : pendingSave.future;
  @override
  Future<bool> hasSaved() async => false;
  @override
  Future<InteractionLogDraft?> load() async => current;
  @override
  Future<void> clear() async => current = null;
  @override
  void release() => current = null;
}

InteractionLogDraft _draft({int helped = 2, List<PersonInteraction> people = const []}) =>
    InteractionLogDraft(log: InteractionLog(peopleHelped: helped, wantsPerPersonDetails: true, people: people));

void main() {
  group('person form', () {
    test('a double tap on Save Person adds the person once', () async {
      final drafts = _Drafts(_draft());
      final vm = PersonInteractionViewModel(drafts, null)
        ..update((p) => p.copyWith(firstName: 'Sam'))
        ..skipTo4();
      final first = vm.next();
      final second = vm.next();
      drafts.pendingSave.complete();
      expect(await first, isA<OpenPeopleList>());
      expect(await second, isA<StayOnStep>());
      expect(drafts.current!.log.people, hasLength(1));
    });

    test('typing marks the form as changed', () {
      final vm = PersonInteractionViewModel(_Drafts(_draft()), null);
      expect(vm.hasChanges, isFalse);
      vm.update((p) => p.copyWith(firstName: 'S'));
      expect(vm.hasChanges, isTrue);
    });
  });

  group('people list', () {
    const sam = PersonInteraction(firstName: 'Sam');

    test('more people than question 5 blocks Next', () {
      final vm = PeopleListViewModel(_Drafts(_draft(helped: 1, people: [sam, sam])));
      expect(vm.tooMany, isTrue);
      expect(vm.next(), isA<StayOnStep>());
      vm.dispose();
    });

    test('remove works even if saving to the device fails', () async {
      final drafts = _Drafts(_draft(people: [sam, sam]))..failSave = true;
      final vm = PeopleListViewModel(drafts);
      await vm.remove(0);
      expect(drafts.current!.log.people, hasLength(1));
      expect(vm.next(), isA<OpenConsent>());
      vm.dispose();
    });
  });
}

extension on PersonInteractionViewModel {
  /// Steps 1 -> 4 (step 1 is valid once a first name is set; 2 and 3 are skippable).
  void skipTo4() {
    next();
    skip();
    skip();
  }
}

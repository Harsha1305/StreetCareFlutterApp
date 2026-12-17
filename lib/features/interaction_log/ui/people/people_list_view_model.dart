import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/interaction_log.dart';
import '../../domain/log_nav.dart';
import '../../domain/log_repositories.dart';
import '../../domain/log_step.dart';

/// People entered for Q7 = Yes. Reads and edits the shared draft.
class PeopleListViewModel extends ChangeNotifier {
  PeopleListViewModel(this._drafts) {
    _sub = _drafts.watch().listen((_) => notifyListeners());
  }

  final LogDraftRepository _drafts;
  late final StreamSubscription<InteractionLogDraft?> _sub;

  /// Null when no flow is open (deep link, or the draft was released): the screen returns to the form.
  InteractionLogDraft? get draft => _drafts.current;
  List<PersonInteraction> get people => draft?.log.people ?? const [];
  int get peopleHelped => draft?.log.peopleHelped ?? 0;

  /// One entry per person helped (Q5) at most.
  bool get canAddMore => people.length < peopleHelped;

  /// More people entered than Q5 says were helped (Q5 was lowered afterwards).
  /// Next stays off until a person is removed or Q5 is raised.
  bool get tooMany => people.length > peopleHelped;

  LogNav add() => canAddMore ? const OpenPersonForm() : const StayOnStep();
  LogNav edit(int index) => OpenPersonForm(index);

  Future<void> remove(int index) async {
    final d = draft;
    if (d == null || index < 0 || index >= people.length) return;
    final list = [...people]..removeAt(index);
    _drafts.put(d.copyWith(log: d.log.copyWith(people: list), isPristine: false));
    try {
      await _drafts.save();
    } catch (_) {
      // Secure storage unavailable: kept in memory, saved on the next navigation.
    }
  }

  LogNav previous() => const ShowStep(LogStep.perPersonDetails);
  LogNav next() => tooMany ? const StayOnStep() : const OpenConsent();

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

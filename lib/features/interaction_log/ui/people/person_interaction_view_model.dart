import '../../../../core/view_model.dart';
import '../../domain/interaction_log.dart';
import '../../domain/log_nav.dart';
import '../../domain/log_repositories.dart';
import '../../domain/log_step.dart';
import '../../domain/log_step_rules.dart';

class PersonUiState {
  const PersonUiState({required this.person, this.step = 1, this.errors = const {}, this.isBusy = false});

  /// The person being edited. Written to the draft only on Save.
  final PersonInteraction person;

  /// 1..[PersonInteractionViewModel.stepCount]
  final int step;
  final Map<String, String> errors;
  final bool isBusy;

  PersonUiState copyWith({PersonInteraction? person, int? step, Map<String, String>? errors, bool? isBusy}) =>
      PersonUiState(
        person: person ?? this.person,
        step: step ?? this.step,
        errors: errors ?? this.errors,
        isBusy: isBusy ?? this.isBusy,
      );
}

/// 4-step form for one person (`/log/new/people/:index`, index `new` or a number).
/// 1 who and where (name required), 2 help given, 3 further help needed, 4 follow-up and notes.
class PersonInteractionViewModel extends ViewModel<PersonUiState> {
  PersonInteractionViewModel(this._drafts, this.index)
      : super(PersonUiState(person: _initial(_drafts.current, index)));

  static const stepCount = 4;

  final LogDraftRepository _drafts;

  /// Null = adding a new person.
  final int? index;

  /// True once anything was typed or picked; leaving step 1 then asks first.
  bool get hasChanges => _changed;
  bool _changed = false;

  /// Set when Save Person starts, so a second tap cannot add the person twice.
  bool _saved = false;

  bool get hasDraft => _drafts.current != null;
  bool get isNew => index == null;
  bool get canSkip => LogStepRules.isPersonStepSkippable(state.step);

  /// New people start with the log's place and start time.
  static PersonInteraction _initial(InteractionLogDraft? d, int? index) {
    final log = d?.log;
    if (log == null) return const PersonInteraction();
    if (index != null && index >= 0 && index < log.people.length) return log.people[index];
    return PersonInteraction(
      locationLandmark: [log.addr1, log.city].where((s) => s.isNotEmpty).join(', '),
      state: log.state,
      zip: log.zipcode,
      time: log.start,
    );
  }

  void update(PersonInteraction Function(PersonInteraction p) change) {
    _changed = true;
    state = state.copyWith(person: change(state.person), errors: const {});
  }

  Future<LogNav> next() async {
    if (state.isBusy || _saved) return const StayOnStep();
    final r = LogStepRules.validatePersonStep(state.step, state.person);
    if (!r.isValid) {
      state = state.copyWith(errors: r.errors);
      return const StayOnStep();
    }
    if (state.step < stepCount) {
      state = state.copyWith(step: state.step + 1, errors: const {});
      return const StayOnStep();
    }
    return _saveAndClose();
  }

  Future<LogNav> skip() async {
    if (!canSkip || state.isBusy || _saved) return const StayOnStep();
    state = state.copyWith(step: state.step + 1, errors: const {});
    return const StayOnStep();
  }

  /// Step 1 Previous leaves without saving this person.
  LogNav previous() {
    if (state.isBusy) return const StayOnStep();
    if (state.step > 1) {
      state = state.copyWith(step: state.step - 1, errors: const {});
      return const StayOnStep();
    }
    final noneYet = _drafts.current?.log.people.isEmpty ?? true;
    return noneYet ? const ShowStep(LogStep.perPersonDetails) : const OpenPeopleList();
  }

  Future<LogNav> _saveAndClose() async {
    final d = _drafts.current;
    if (d == null) return const ShowStep(LogStep.when);
    _saved = true;
    final people = [...d.log.people];
    final i = index;
    if (i != null && i >= 0 && i < people.length) {
      people[i] = state.person;
    } else {
      people.add(state.person);
    }
    _drafts.put(d.copyWith(log: d.log.copyWith(people: people), isPristine: false));
    state = state.copyWith(isBusy: true);
    try {
      await _drafts.save();
    } catch (_) {
      // Kept in memory; saved on the next navigation.
    }
    state = state.copyWith(isBusy: false);
    return const OpenPeopleList();
  }
}

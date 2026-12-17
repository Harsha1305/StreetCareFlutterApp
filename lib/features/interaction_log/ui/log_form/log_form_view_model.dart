import 'dart:async';

import '../../../../core/feature_flags/feature_flag_repository.dart';
import '../../../../core/view_model.dart';
import '../../../auth/domain/app_user.dart';
import '../../domain/interaction_log.dart';
import '../../domain/log_nav.dart';
import '../../domain/log_repositories.dart';
import '../../domain/log_step.dart';
import '../../domain/log_step_rules.dart';

/// Which dialog the screen shows before the form opens.
enum DraftPrompt {
  /// A flow is already open in memory (back from the people list, etc.): continue silently.
  none,

  /// "Resume previous session?" (Continue Draft / Start Fresh).
  resume,

  /// "Thanks for helping out!" then a fresh form at Q1.
  welcome,
}

class LogFormUiState {
  const LogFormUiState({this.isReady = false, this.errors = const {}, this.isBusy = false});

  /// False until the draft is chosen (continue or fresh).
  final bool isReady;

  /// Field key -> message for the current step.
  final Map<String, String> errors;
  final bool isBusy;

  LogFormUiState copyWith({bool? isReady, Map<String, String>? errors, bool? isBusy}) => LogFormUiState(
        isReady: isReady ?? this.isReady,
        errors: errors ?? this.errors,
        isBusy: isBusy ?? this.isBusy,
      );
}

/// Drives the 7 questions of [LogFormScreen].
///
/// The draft itself lives in [LogDraftRepository] (the one shared owner), so the
/// people, person and consent ViewModels see the same data. This ViewModel keeps
/// only UI state (errors, busy) and returns [LogNav] values for navigation.
class LogFormViewModel extends ViewModel<LogFormUiState> {
  LogFormViewModel(this._drafts, this._flags, this._currentUser) : super(const LogFormUiState()) {
    _sub = _drafts.watch().listen((_) {
      if (!isDisposed) notifyListeners();
    });
  }

  final LogDraftRepository _drafts;
  final FeatureFlagRepository _flags;
  final AppUser? Function() _currentUser;
  late final StreamSubscription<InteractionLogDraft?> _sub;

  InteractionLogDraft? get draft => _drafts.current;
  InteractionLog get log => draft?.log ?? const InteractionLog();
  LogStep get step => draft?.step ?? LogStep.when;
  bool get canSkip => LogStepRules.isSkippable(step);
  bool get canGoBack => step.previous != null;
  bool get clearsOnExit => _flags.clearFormOnWorkflowExit;

  List<StepStatus> get statuses =>
      [for (final s in LogStep.values) draft?.statuses[s] ?? StepStatus.empty];

  // ---------------------------------------------------------------- entry

  /// Decides the entry dialog. Same rules for every entry point
  /// (How to Help card 4, the Interaction Log FAB, Add Another Interaction).
  Future<DraftPrompt> init() async {
    if (_drafts.current != null) {
      state = state.copyWith(isReady: true);
      return DraftPrompt.none;
    }
    if (_flags.showILDraftResumeDialog && await _drafts.hasSaved()) return DraftPrompt.resume;
    return DraftPrompt.welcome;
  }

  /// "Continue Draft": loads the saved draft; falls back to a fresh form if it is unreadable.
  Future<void> continueDraft() async {
    final loaded = await _drafts.load();
    if (loaded == null) return startFresh();
    state = state.copyWith(isReady: true, errors: const {});
  }

  /// "Start Fresh" / welcome OK: deletes any saved draft and opens Q1,
  /// prefilled with the signed-in user's name and email (prefill keeps it pristine).
  Future<void> startFresh() async {
    await _drafts.clear();
    final u = _currentUser();
    _drafts.put(InteractionLogDraft(
      log: InteractionLog(
        firstName: u?.firstName ?? '',
        lastName: u?.lastName ?? '',
        email: u?.email ?? '',
        timezone: DateTime.now().timeZoneName,
      ),
    ));
    state = state.copyWith(isReady: true, errors: const {});
  }

  // ---------------------------------------------------------------- editing

  /// Every field change goes through here (memory only; saved on navigation).
  void update(InteractionLog Function(InteractionLog log) change) {
    final d = draft;
    if (d == null) return;
    _drafts.put(d.copyWith(
      log: change(d.log),
      isPristine: false,
      statuses: {...d.statuses, d.step: StepStatus.touched},
    ));
    if (state.errors.isNotEmpty) state = state.copyWith(errors: const {});
  }

  /// Q7 answer. Choosing No keeps any people already entered, but they are not submitted.
  void answerPerPerson(bool wants) => update((l) => l.copyWith(wantsPerPersonDetails: wants));

  // ---------------------------------------------------------------- navigation

  Future<LogNav> next() async {
    final d = draft;
    if (d == null) return const ExitForm();
    if (state.isBusy) return const StayOnStep(); // a save is running (for example a fast double tap)
    final result = LogStepRules.validate(d.step, d.log);
    if (!result.isValid) {
      state = state.copyWith(errors: result.errors);
      return const StayOnStep();
    }
    // Next on an empty page counts as Skip.
    final status = result.isEmpty && canSkip ? StepStatus.skipped : StepStatus.valid;
    return _leaveStep(d, status);
  }

  Future<LogNav> skip() async {
    final d = draft;
    if (d == null || !canSkip || state.isBusy) return const StayOnStep();
    return _leaveStep(d, StepStatus.skipped);
  }

  Future<LogNav> previous() async {
    final d = draft;
    final prev = d?.step.previous;
    if (d == null || prev == null || state.isBusy) return const StayOnStep();
    return _moveTo(d, prev);
  }

  /// Progress-dot tap: jump without validating (the dot shows what is still open).
  Future<LogNav> goToStep(LogStep target) async {
    final d = draft;
    if (d == null || target == d.step || state.isBusy) return const StayOnStep();
    return _moveTo(d, target);
  }

  /// Syncs the step from the URL (`/log/new?step=n`) without saving.
  void goToStepSilently(LogStep target) {
    final d = draft;
    if (d == null || d.step == target) return;
    _drafts.put(d.copyWith(step: target));
    state = state.copyWith(errors: const {});
  }

  Future<LogNav> _leaveStep(InteractionLogDraft d, StepStatus status) async {
    final marked = d.copyWith(statuses: {...d.statuses, d.step: status});
    final nextStep = d.step.next;
    if (nextStep != null) return _moveTo(marked, nextStep);

    // Last question (Q7).
    _drafts.put(marked);
    await _save();
    if (marked.log.wantsPerPersonDetails == true) {
      return marked.log.people.isEmpty ? const OpenPersonForm() : const OpenPeopleList();
    }
    return const OpenConsent();
  }

  Future<LogNav> _moveTo(InteractionLogDraft d, LogStep target) async {
    _drafts.put(d.copyWith(step: target));
    state = state.copyWith(errors: const {});
    await _save();
    return ShowStep(target);
  }

  Future<void> _save() async {
    state = state.copyWith(isBusy: true);
    try {
      await _drafts.save();
    } catch (_) {
      // Secure storage unavailable: the in-memory draft still works for this session.
    } finally {
      state = state.copyWith(isBusy: false);
    }
  }

  /// Back arrow / system back on Q1, or "Leave form?" confirmed.
  /// Follows the `clearFormOnWorkflowExit` flag: clear, or keep the saved draft.
  Future<LogNav> leave() async {
    if (_flags.clearFormOnWorkflowExit) {
      await _drafts.clear();
    } else {
      await _save();
      _drafts.release();
    }
    return const ExitForm();
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

import 'dart:async';

import '../../../../core/result/result.dart';
import '../../../../core/view_model.dart';
import '../../../auth/domain/app_user.dart';
import '../../domain/interaction_log.dart';
import '../../domain/log_nav.dart';
import '../../domain/log_repositories.dart';
import '../../domain/log_step.dart';

sealed class SubmitResult {
  const SubmitResult();
}

class Submitted extends SubmitResult {
  const Submitted(this.logId);
  final String logId;
}

/// The draft was never changed (or no flow is open).
class NothingToSubmit extends SubmitResult {
  const NothingToSubmit();
}

class SubmitFailed extends SubmitResult {
  const SubmitFailed(this.message);
  final String message;
}

class ConsentUiState {
  const ConsentUiState({this.isSubmitting = false, this.error});
  final bool isSubmitting;
  final String? error;
}

/// Last screen before submit. Owns the "share publicly" choice and the submit call.
/// Submit sequence (review doc Figure 3): screen -> this ViewModel ->
/// InteractionLogRepository.submit(log, uid) -> FirestoreInteractionLogDS write batch.
class LogConsentViewModel extends ViewModel<ConsentUiState> {
  LogConsentViewModel(this._drafts, this._logs, this._currentUser) : super(const ConsentUiState()) {
    _sub = _drafts.watch().listen((_) {
      if (!isDisposed) notifyListeners();
    });
  }

  static const failureMessage = "Couldn't submit right now. Please try again.";

  final LogDraftRepository _drafts;
  final InteractionLogRepository _logs;
  final AppUser? Function() _currentUser;
  late final StreamSubscription<InteractionLogDraft?> _sub;

  InteractionLogDraft? get draft => _drafts.current;

  /// True once submitted: the draft is gone on purpose, so the screen must not bounce back to the form.
  bool get isDone => _done;
  bool _done = false;

  bool get isPublic => draft?.log.isPublic ?? false;

  void toggleConsent(bool value) {
    final d = draft;
    if (d == null) return;
    _drafts.put(d.copyWith(log: d.log.copyWith(isPublic: value), isPristine: false));
  }

  /// Back to the people list (Q7 = Yes) or Q7.
  LogNav previous() =>
      draft?.log.wantsPerPersonDetails == true ? const OpenPeopleList() : const ShowStep(LogStep.perPersonDetails);

  Future<SubmitResult> submit() async {
    if (state.isSubmitting) return const SubmitFailed('Already submitting.');
    final d = draft;
    final user = _currentUser();
    if (d == null || d.isPristine) return const NothingToSubmit();
    if (user == null) {
      state = const ConsentUiState(error: 'Please sign in again to submit.');
      return const SubmitFailed('Please sign in again to submit.');
    }

    state = const ConsentUiState(isSubmitting: true);
    final result = await _logs.submit(d.log, user.uid, role: user.role);
    switch (result) {
      case Success(:final value):
        _done = true;
        await _drafts.clear(); // the draft holds personal data; drop it once it is in Firestore
        state = const ConsentUiState();
        return Submitted(value);
      case Failure():
        await _drafts.save(); // keep the answers for a retry or a later session
        state = const ConsentUiState(error: failureMessage);
        return const SubmitFailed(failureMessage);
    }
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

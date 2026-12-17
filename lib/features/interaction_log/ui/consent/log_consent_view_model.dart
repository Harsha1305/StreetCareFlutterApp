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
  const Submitted(this.logId, {this.queued = false});
  final String logId;

  /// No connection: Firestore keeps the write on the phone (also across restarts)
  /// and sends it when the connection returns.
  final bool queued;
}

/// The draft was never changed (or no flow is open).
class NothingToSubmit extends SubmitResult {
  const NothingToSubmit();
}

/// Failed; the message is in [ConsentUiState.error].
class SubmitFailed extends SubmitResult {
  const SubmitFailed();
}

/// A submit is already running (for example a fast double tap): nothing to show.
class SubmitIgnored extends SubmitResult {
  const SubmitIgnored();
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

  /// Ids of this submission, kept for retries (see [SubmissionIds]).
  SubmissionIds? _ids;

  InteractionLogDraft? get draft => _drafts.current;

  bool get isPublic => draft?.log.isPublic ?? false;

  void toggleConsent(bool value) {
    final d = draft;
    if (d == null || state.isSubmitting) return;
    _drafts.put(d.copyWith(log: d.log.copyWith(isPublic: value), isPristine: false));
  }

  /// Back to the people list (Q7 = Yes) or Q7.
  LogNav previous() =>
      draft?.log.wantsPerPersonDetails == true ? const OpenPeopleList() : const ShowStep(LogStep.perPersonDetails);

  Future<SubmitResult> submit() async {
    if (state.isSubmitting) return const SubmitIgnored();
    final d = draft;
    final user = _currentUser();
    if (d == null || d.isPristine) return const NothingToSubmit();
    if (user == null) return _fail('Please sign in again to submit.');

    state = const ConsentUiState(isSubmitting: true);
    final ids = _ids ??= _logs.newIds();
    final result = await _logs.submit(d.log, user.uid, ids: ids, role: user.role);
    switch (result) {
      case Success(:final value):
        return _finish(Submitted(value));
      // A timeout means the batch is queued on the phone, not lost: Firestore
      // sends it when the connection returns. Treat it as done, so the volunteer
      // does not submit the same log again later.
      case Failure(failure: AppFailure(kind: FailureKind.timeout)):
        return _finish(Submitted(ids.logId, queued: true));
      case Failure():
        await _quietly(_drafts.save); // keep the answers for a retry or a later session
        return _fail(failureMessage);
    }
  }

  /// The log is in Firestore or queued for it. The draft holds personal data, so
  /// drop it; a storage error here must not turn a submit into a retry.
  Future<SubmitResult> _finish(Submitted result) async {
    await _quietly(_drafts.clear);
    state = const ConsentUiState();
    return result;
  }

  SubmitResult _fail(String message) {
    state = ConsentUiState(error: message);
    return const SubmitFailed();
  }

  static Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // Secure storage unavailable: nothing more to do here.
    }
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

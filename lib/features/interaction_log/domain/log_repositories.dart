/// Interaction Log repository interfaces. ViewModels depend only on these.
library;

import '../../../core/result/result.dart';
import '../../auth/domain/app_user.dart';
import 'interaction_log.dart';
import 'public_log_card.dart';

/// Document ids for one submission. Every retry of the same submission uses the
/// same ids, so a write that timed out but still reaches the server later is
/// overwritten by the retry instead of creating a duplicate log.
class SubmissionIds {
  SubmissionIds(this.logId, this._newHelpRequestId);

  final String logId;
  final String Function() _newHelpRequestId;
  final _helpRequestIds = <String>[];

  /// The first [count] help-request ids: the same ids on every call.
  List<String> helpRequestIds(int count) {
    while (_helpRequestIds.length < count) {
      _helpRequestIds.add(_newHelpRequestId());
    }
    return _helpRequestIds.sublist(0, count);
  }
}

abstract interface class InteractionLogRepository {
  /// Fresh ids for a new submission (no network call).
  SubmissionIds newIds();

  /// Writes one InteractionLog and one HelpRequest per person in a single batch,
  /// under [ids]. Returns the log id.
  Future<Result<String>> submit(
    InteractionLog log,
    String uid, {
    required SubmissionIds ids,
    UserRole role = UserRole.accountHolder,
  });
}

/// The one owner of the in-progress draft, shared by the form, people and
/// consent ViewModels. The draft belongs to the signed-in user: it is stored
/// under their uid and deleted on sign-out.
abstract interface class LogDraftRepository {
  /// Draft of the current flow, kept in memory (null when no flow is open).
  InteractionLogDraft? get current;

  /// Emits whenever [current] changes.
  Stream<InteractionLogDraft?> watch();

  /// True if the signed-in user has a saved draft on this device.
  Future<bool> hasSaved();

  /// Loads the signed-in user's saved draft into memory.
  Future<InteractionLogDraft?> load();

  /// Updates the in-memory draft only (every keystroke).
  void put(InteractionLogDraft draft);

  /// Writes the in-memory draft to secure storage (every Next/Skip/Previous/dot tap).
  Future<void> save();

  /// Deletes the signed-in user's draft, in memory and on disk.
  Future<void> clear();

  /// Forgets the in-memory draft but keeps the saved copy (Save & Exit, account switch).
  void release();
}

abstract interface class PublicLogRepository {
  /// Approved, public logs: new collection paged, legacy collections on page 1.
  Future<Result<PagedResult<PublicLogCard>>> approvedLogs({int limit = 20, Object? cursor});
  Future<Result<void>> flag(PublicLogCard card, String uid);
}

abstract interface class MyLogRepository {
  /// The user's own logs from all 4 collections, newest first.
  Future<Result<List<PublicLogCard>>> myLogs(String uid);

  /// Your Impact = live sums over [myLogs].
  Future<Result<ImpactStats>> impact(String uid);
}

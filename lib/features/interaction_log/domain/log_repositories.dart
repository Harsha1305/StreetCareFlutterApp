/// Interaction Log repository interfaces. ViewModels depend only on these.
library;

import '../../../core/result/result.dart';
import '../../auth/domain/app_user.dart';
import 'interaction_log.dart';
import 'public_log_card.dart';

abstract interface class InteractionLogRepository {
  /// Writes one InteractionLog and one HelpRequest per person in a single batch.
  /// Returns the new log id.
  Future<Result<String>> submit(InteractionLog log, String uid, {UserRole role = UserRole.accountHolder});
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

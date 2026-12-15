import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/interaction_log.dart';

/// One `HelpRequest` document per person (Q7 = Yes). Replaces FirestoreHelpRequest.
/// Person state/zip and "Other" text are «proposed» (not in the rules allow-list).
class HelpRequestDto {
  const HelpRequestDto._();

  /// The 16 fields the current rules allow.
  static const allowedKeys = {
    'interactionLogDocId', 'firstName', 'lastName', 'locationLandmark',
    'timestampOfInteraction', 'helpProvidedCategory', 'furtherHelpCategory',
    'followUpTimestamp', 'additionalDetails', 'interactionLogFirstName', 'isPublic',
    'status', 'lastModifiedTimestamp', 'lastActionPerformed', 'completedTimestamp', 'isCompleted',
  };

  static Map<String, dynamic> toFirestore(
    PersonInteraction p, {
    required String logId,
    required InteractionLog log,
    required String status,
  }) =>
      {
        'interactionLogDocId': logId,
        'firstName': p.firstName.trim(),
        'lastName': p.lastName.trim(),
        'locationLandmark': p.locationLandmark.trim(),
        'timestampOfInteraction': Timestamp.fromDate(p.time ?? log.start ?? DateTime.now()),
        'helpProvidedCategory': p.helpProvided.map((t) => t.label).toList(),
        'furtherHelpCategory': p.furtherHelp.map((t) => t.label).toList(),
        'followUpTimestamp': p.followUp == null ? null : Timestamp.fromDate(p.followUp!),
        'additionalDetails': p.details.trim(),
        'interactionLogFirstName': log.firstName.trim(),
        'isPublic': log.isPublic,
        'status': status,
        'lastModifiedTimestamp': FieldValue.serverTimestamp(),
        'lastActionPerformed': 'submit',
        'completedTimestamp': null,
        'isCompleted': false,
      };
}

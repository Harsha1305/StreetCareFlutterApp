import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../../../../core/config/app_config.dart';
import '../../domain/interaction_log.dart';

/// Maps the domain [InteractionLog] to the existing `InteractionLog` document
/// (replaces FirestoreInteractionLog in the Kotlin app). Only the fields allowed
/// by `interactionLogHasOnlyAllowedFields` in firestore.rules are written,
/// unless WRITE_PROPOSED_FIELDS is on. A contract test guards the key set.
class InteractionLogDto {
  const InteractionLogDto._();

  /// The 28 fields the current rules allow.
  static const allowedKeys = {
    'userId', 'outreachId', 'firstName', 'lastName', 'email', 'phoneNumber',
    'interactionDate', 'startTimestamp', 'endTimestamp', 'listOfSupportsProvided',
    'numPeopleHelped', 'carePackagesDistributed', 'carePackageContents',
    'numPeopleJoined', 'addr1', 'addr2', 'city', 'state', 'zipcode',
    'country', 'helpRequestCount', 'helpRequestDocIds', 'isPublic',
    'status', 'lastModifiedTimestamp', 'lastActionPerformed', 'isFlagged', 'flaggedByUser',
  };

  static Map<String, dynamic> toFirestore(
    InteractionLog log, {
    required String uid,
    required String status,
    required List<String> helpRequestIds,
  }) {
    final start = log.start ?? DateTime.now();
    final map = <String, dynamic>{
      'userId': uid,
      'firstName': log.firstName.trim(),
      'lastName': log.lastName.trim(),
      'email': log.email.trim(),
      'phoneNumber': log.phone.trim(),
      // Same derivation as the Kotlin app: UTC calendar date of the start.
      'interactionDate': DateFormat('yyyy-MM-dd').format(start.toUtc()),
      'startTimestamp': Timestamp.fromDate(start),
      'endTimestamp': Timestamp.fromDate(log.end ?? start),
      'listOfSupportsProvided': log.supports.map((t) => t.label).toList(),
      'numPeopleHelped': log.peopleHelped,
      'numPeopleJoined': log.peopleJoined,
      'carePackagesDistributed': log.careItemsCount,
      'carePackageContents': log.careItems,
      'addr1': log.addr1.trim(),
      'addr2': '',
      'city': log.city.trim(),
      'state': log.state.trim(),
      'zipcode': log.zipcode.trim(),
      'country': 'USA',
      'helpRequestCount': helpRequestIds.length,
      'helpRequestDocIds': helpRequestIds,
      'isPublic': log.isPublic,
      'status': status,
      'lastModifiedTimestamp': FieldValue.serverTimestamp(),
      'lastActionPerformed': 'submit',
      'isFlagged': false,
      'flaggedByUser': '',
    };
    if (AppConfig.writeProposedFields) {
      map.addAll({
        'timezone': log.timezone,
        'locationDescription': log.locationDescription.trim(),
        'otherSupport': log.otherSupport.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    return map;
  }
}

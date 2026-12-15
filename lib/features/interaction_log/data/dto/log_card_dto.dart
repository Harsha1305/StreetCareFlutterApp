import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/firestore_parsing.dart';
import '../../domain/public_log_card.dart';

typedef Doc = DocumentSnapshot<Map<String, dynamic>>;

/// Reads the 4 log collections (each with its own field names) into [PublicLogCard].
/// Contact fields are never copied.
class LogCardDto {
  const LogCardDto._();

  static PublicLogCard fromInteractionLog(Doc doc) {
    final d = doc.data() ?? const {};
    return PublicLogCard(
      id: doc.id,
      source: LogSource.interactionLog,
      authorId: asString(d['userId']),
      date: asDate(d['startTimestamp']),
      city: asString(d['city']),
      state: asString(d['state']),
      peopleHelped: asInt(d['numPeopleHelped']),
      itemsDonated: asInt(d['carePackagesDistributed']),
      tags: asStringList(d['listOfSupportsProvided']),
      isFlagged: asBool(d['isFlagged']),
      status: asString(d['status']),
      isPublic: asBool(d['isPublic']),
    );
  }

  static PublicLogCard fromWebProd(Doc doc) {
    final d = doc.data() ?? const {};
    return PublicLogCard(
      id: doc.id,
      source: LogSource.visitLogWebProd,
      authorId: asString(d['uid']),
      date: asDate(d['dateTime']),
      city: asString(d['city']),
      state: asString(firstOf(d, ['stateAbbv', 'state'])),
      peopleHelped: asInt(d['numberPeopleHelped']),
      itemsDonated: asInt(d['itemQty']),
      tags: asStringList(d['whatGiven']),
      isFlagged: asBool(d['isFlagged']),
      status: asString(d['status']),
      isPublic: asBool(d['public']),
    );
  }

  static const _bookNewTags = {
    'foodAndDrinks': 'Food & Drinks',
    'clothes': 'Clothes',
    'hygiene': 'Hygiene Products',
    'wellness': 'Wellness/Emotional Support',
    'medical': 'Medical Help/Doctor',
    'social': 'Social Worker/Psychiatrist',
    'legal': 'Lawyer/Legal',
    'other': 'Other',
  };

  static PublicLogCard fromBookNew(Doc doc) {
    final d = doc.data() ?? const {};
    final tags = [for (final e in _bookNewTags.entries) if (asBool(d[e.key])) e.value];
    return PublicLogCard(
      id: doc.id,
      source: LogSource.visitLogBookNew,
      authorId: asString(d['uid']),
      date: asDate(d['whenVisit']),
      city: asString(d['whereVisit']),
      peopleHelped: asInt(d['peopleHelped']),
      itemsDonated: asInt(d['itemQty']),
      tags: tags.isEmpty ? asStringList(d['whatGiven']) : tags,
      status: asString(d['status']),
      isPublic: asBool(d['isPublic']),
    );
  }

  static PublicLogCard fromBookOld(Doc doc) {
    final d = doc.data() ?? const {};
    final loc = d['Location'];
    return PublicLogCard(
      id: doc.id,
      source: LogSource.visitLogBook,
      authorId: asString(d['uid']),
      date: asDate(d['whenVisit']),
      city: loc is Map ? asString(loc['city']) : asString(d['whereVisit']),
      state: loc is Map ? asString(loc['state']) : '',
      peopleHelped: asInt(firstOf(d, ['peopleHelped', 'NumberOfPeopleHelped'])),
      itemsDonated: asInt(firstOf(d, ['itemQty', 'number_of_items_donated'])),
      status: asString(d['status']),
      isPublic: false,
    );
  }
}

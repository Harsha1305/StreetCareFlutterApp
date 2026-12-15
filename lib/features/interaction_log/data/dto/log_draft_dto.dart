import '../../domain/interaction_log.dart';
import '../../domain/log_step.dart';
import '../../domain/support_type.dart';

/// JSON form of the draft for secure storage. Support types are stored by their
/// stable key (enum name), not by the display label.
class LogDraftDto {
  const LogDraftDto._();

  static const version = 2;

  static Map<String, dynamic> toJson(InteractionLogDraft d) => {
        'version': version,
        'step': d.step.name,
        'statuses': {for (final e in d.statuses.entries) e.key.name: e.value.name},
        'isPristine': d.isPristine,
        'updatedAt': (d.updatedAt ?? DateTime.now()).toIso8601String(),
        'log': _log(d.log),
      };

  static InteractionLogDraft? fromJson(Map<String, dynamic> j) {
    if (j['version'] != version) return null; // unknown or older format
    final statuses = <LogStep, StepStatus>{};
    final raw = j['statuses'];
    if (raw is Map) {
      for (final e in raw.entries) {
        final step = LogStep.values.where((s) => s.name == e.key).firstOrNull;
        final status = StepStatus.values.where((s) => s.name == e.value).firstOrNull;
        if (step != null && status != null) statuses[step] = status;
      }
    }
    return InteractionLogDraft(
      log: _logFrom(Map<String, dynamic>.from(j['log'] as Map)),
      step: LogStep.values.where((s) => s.name == j['step']).firstOrNull ?? LogStep.when,
      statuses: statuses,
      isPristine: j['isPristine'] as bool? ?? false,
      updatedAt: DateTime.tryParse(j['updatedAt'] as String? ?? ''),
    );
  }

  static Map<String, dynamic> _log(InteractionLog l) => {
        'start': l.start?.toIso8601String(),
        'end': l.end?.toIso8601String(),
        'timezone': l.timezone,
        'firstName': l.firstName,
        'lastName': l.lastName,
        'email': l.email,
        'phone': l.phone,
        'addr1': l.addr1,
        'city': l.city,
        'state': l.state,
        'zipcode': l.zipcode,
        'locationDescription': l.locationDescription,
        'supports': _keys(l.supports),
        'otherSupport': l.otherSupport,
        'peopleHelped': l.peopleHelped,
        'peopleJoined': l.peopleJoined,
        'careItemsCount': l.careItemsCount,
        'careItemsText': l.careItemsText,
        'wantsPerPersonDetails': l.wantsPerPersonDetails,
        'people': l.people.map(_person).toList(),
        'isPublic': l.isPublic,
      };

  static InteractionLog _logFrom(Map<String, dynamic> j) => InteractionLog(
        start: _date(j['start']),
        end: _date(j['end']),
        timezone: _s(j['timezone']),
        firstName: _s(j['firstName']),
        lastName: _s(j['lastName']),
        email: _s(j['email']),
        phone: _s(j['phone']),
        addr1: _s(j['addr1']),
        city: _s(j['city']),
        state: _s(j['state']),
        zipcode: _s(j['zipcode']),
        locationDescription: _s(j['locationDescription']),
        supports: _types(j['supports']),
        otherSupport: _s(j['otherSupport']),
        peopleHelped: (j['peopleHelped'] as num?)?.toInt() ?? 1,
        peopleJoined: (j['peopleJoined'] as num?)?.toInt() ?? 0,
        careItemsCount: (j['careItemsCount'] as num?)?.toInt() ?? 0,
        careItemsText: _s(j['careItemsText']),
        wantsPerPersonDetails: j['wantsPerPersonDetails'] as bool?,
        people: ((j['people'] as List?) ?? const [])
            .map((e) => _personFrom(Map<String, dynamic>.from(e as Map)))
            .toList(),
        isPublic: j['isPublic'] as bool? ?? false,
      );

  static Map<String, dynamic> _person(PersonInteraction p) => {
        'firstName': p.firstName,
        'lastName': p.lastName,
        'locationLandmark': p.locationLandmark,
        'state': p.state,
        'zip': p.zip,
        'time': p.time?.toIso8601String(),
        'helpProvided': _keys(p.helpProvided),
        'helpProvidedOther': p.helpProvidedOther,
        'furtherHelp': _keys(p.furtherHelp),
        'furtherHelpOther': p.furtherHelpOther,
        'followUp': p.followUp?.toIso8601String(),
        'details': p.details,
      };

  static PersonInteraction _personFrom(Map<String, dynamic> j) => PersonInteraction(
        firstName: _s(j['firstName']),
        lastName: _s(j['lastName']),
        locationLandmark: _s(j['locationLandmark']),
        state: _s(j['state']),
        zip: _s(j['zip']),
        time: _date(j['time']),
        helpProvided: _types(j['helpProvided']),
        helpProvidedOther: _s(j['helpProvidedOther']),
        furtherHelp: _types(j['furtherHelp']),
        furtherHelpOther: _s(j['furtherHelpOther']),
        followUp: _date(j['followUp']),
        details: _s(j['details']),
      );

  static List<String> _keys(Set<SupportType> s) => s.map((t) => t.name).toList();
  static Set<SupportType> _types(Object? v) =>
      v is List ? v.map((e) => SupportType.fromKey('$e')).whereType<SupportType>().toSet() : {};
  static String _s(Object? v) => v is String ? v : '';
  static DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v) : null;
}

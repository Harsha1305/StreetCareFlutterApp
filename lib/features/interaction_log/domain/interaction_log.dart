import 'log_step.dart';
import 'support_type.dart';

/// One person helped (Q7 = Yes). Was `IndividualInteraction` in the Kotlin app.
class PersonInteraction {
  const PersonInteraction({
    this.firstName = '',
    this.lastName = '',
    this.locationLandmark = '',
    this.state = '',
    this.zip = '',
    this.time,
    this.helpProvided = const {},
    this.helpProvidedOther = '',
    this.furtherHelp = const {},
    this.furtherHelpOther = '',
    this.followUp,
    this.details = '',
  });

  final String firstName;
  final String lastName;
  final String locationLandmark;
  final String state;
  final String zip;
  final DateTime? time;
  final Set<SupportType> helpProvided;
  final String helpProvidedOther;
  final Set<SupportType> furtherHelp;
  final String furtherHelpOther;
  final DateTime? followUp;
  final String details;

  String get displayName => [firstName, lastName].where((s) => s.isNotEmpty).join(' ');

  PersonInteraction copyWith({
    String? firstName,
    String? lastName,
    String? locationLandmark,
    String? state,
    String? zip,
    DateTime? time,
    Set<SupportType>? helpProvided,
    String? helpProvidedOther,
    Set<SupportType>? furtherHelp,
    String? furtherHelpOther,
    DateTime? followUp,
    String? details,
  }) =>
      PersonInteraction(
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
        locationLandmark: locationLandmark ?? this.locationLandmark,
        state: state ?? this.state,
        zip: zip ?? this.zip,
        time: time ?? this.time,
        helpProvided: helpProvided ?? this.helpProvided,
        helpProvidedOther: helpProvidedOther ?? this.helpProvidedOther,
        furtherHelp: furtherHelp ?? this.furtherHelp,
        furtherHelpOther: furtherHelpOther ?? this.furtherHelpOther,
        followUp: followUp ?? this.followUp,
        details: details ?? this.details,
      );
}

/// The Interaction Log being filled in. Pure Dart: no Flutter, no Firebase.
class InteractionLog {
  const InteractionLog({
    this.start,
    this.end,
    this.timezone = '',
    this.firstName = '',
    this.lastName = '',
    this.email = '',
    this.phone = '',
    this.addr1 = '',
    this.city = '',
    this.state = '',
    this.zipcode = '',
    this.locationDescription = '',
    this.supports = const {},
    this.otherSupport = '',
    this.peopleHelped = 1,
    this.peopleJoined = 0,
    this.careItemsCount = 0,
    this.careItemsText = '',
    this.wantsPerPersonDetails,
    this.people = const [],
    this.isPublic = false,
  });

  final DateTime? start;
  final DateTime? end;
  final String timezone;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String addr1;
  final String city;
  final String state;
  final String zipcode;
  final String locationDescription;
  final Set<SupportType> supports;
  final String otherSupport;
  final int peopleHelped;
  final int peopleJoined;
  final int careItemsCount;
  final String careItemsText;
  final bool? wantsPerPersonDetails;
  final List<PersonInteraction> people;
  final bool isPublic;

  /// Q6 text split on commas, trimmed, empties removed.
  List<String> get careItems =>
      careItemsText.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

  InteractionLog copyWith({
    DateTime? start,
    DateTime? end,
    String? timezone,
    String? firstName,
    String? lastName,
    String? email,
    String? phone,
    String? addr1,
    String? city,
    String? state,
    String? zipcode,
    String? locationDescription,
    Set<SupportType>? supports,
    String? otherSupport,
    int? peopleHelped,
    int? peopleJoined,
    int? careItemsCount,
    String? careItemsText,
    bool? wantsPerPersonDetails,
    List<PersonInteraction>? people,
    bool? isPublic,
  }) =>
      InteractionLog(
        start: start ?? this.start,
        end: end ?? this.end,
        timezone: timezone ?? this.timezone,
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
        email: email ?? this.email,
        phone: phone ?? this.phone,
        addr1: addr1 ?? this.addr1,
        city: city ?? this.city,
        state: state ?? this.state,
        zipcode: zipcode ?? this.zipcode,
        locationDescription: locationDescription ?? this.locationDescription,
        supports: supports ?? this.supports,
        otherSupport: otherSupport ?? this.otherSupport,
        peopleHelped: peopleHelped ?? this.peopleHelped,
        peopleJoined: peopleJoined ?? this.peopleJoined,
        careItemsCount: careItemsCount ?? this.careItemsCount,
        careItemsText: careItemsText ?? this.careItemsText,
        wantsPerPersonDetails: wantsPerPersonDetails ?? this.wantsPerPersonDetails,
        people: people ?? this.people,
        isPublic: isPublic ?? this.isPublic,
      );
}

/// What is kept between screens and app restarts: one per signed-in user.
/// Person details are part of the same draft.
class InteractionLogDraft {
  const InteractionLogDraft({
    required this.log,
    this.step = LogStep.when,
    this.statuses = const {},
    this.isPristine = true,
    this.updatedAt,
  });

  final InteractionLog log;
  final LogStep step;
  final Map<LogStep, StepStatus> statuses;

  /// True until the user changes anything (prefill does not count).
  final bool isPristine;
  final DateTime? updatedAt;

  InteractionLogDraft copyWith({
    InteractionLog? log,
    LogStep? step,
    Map<LogStep, StepStatus>? statuses,
    bool? isPristine,
    DateTime? updatedAt,
  }) =>
      InteractionLogDraft(
        log: log ?? this.log,
        step: step ?? this.step,
        statuses: statuses ?? this.statuses,
        isPristine: isPristine ?? this.isPristine,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}

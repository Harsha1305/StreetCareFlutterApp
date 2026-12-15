import 'interaction_log.dart';
import 'log_step.dart';
import 'support_type.dart';

/// Outcome of validating one step.
class StepResult {
  const StepResult({this.errors = const {}, this.isEmpty = false});

  /// Field key -> message. Empty = the step may move on.
  final Map<String, String> errors;

  /// Nothing entered: "Next on an empty page counts as Skip".
  final bool isEmpty;

  bool get isValid => errors.isEmpty;
}

/// Pure validation rules for the Interaction Log, ported from the Kotlin app.
/// No Flutter, no Firebase: unit-tested on their own.
class LogStepRules {
  const LogStepRules._();

  static final _email = RegExp(r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$');
  static final _phone = RegExp(r'^\+[0-9]{7,15}$'); // StringExtensions.isValidPhone
  static final _zip = RegExp(r'^\d{5}$');
  static const maxPeople = 999;
  static const maxAhead = Duration(hours: 12);

  /// Q1 and Q7 cannot be skipped.
  static bool isSkippable(LogStep step) => step != LogStep.when && step != LogStep.perPersonDetails;

  static StepResult validate(LogStep step, InteractionLog log, {DateTime? now}) => switch (step) {
        LogStep.when => validateWhen(log, now: now ?? DateTime.now()),
        LogStep.contact => validateContact(log),
        LogStep.location => validateLocation(log),
        LogStep.support => validateSupport(log),
        LogStep.people => validatePeople(log),
        LogStep.careItems => validateCareItems(log),
        LogStep.perPersonDetails => validatePerPerson(log),
      };

  static StepResult validateWhen(InteractionLog log, {required DateTime now}) {
    final e = <String, String>{};
    if (log.start == null) e['start'] = 'Choose a start date and time.';
    if (log.end == null) e['end'] = 'Choose an end date and time.';
    if (log.start != null && log.end != null && !log.end!.isAfter(log.start!)) {
      e['end'] = 'End time must be after start time.';
    }
    final limit = now.add(maxAhead);
    if (log.start?.isAfter(limit) ?? false) e['start'] = 'Start cannot be more than 12 hours from now.';
    if (log.end?.isAfter(limit) ?? false) e['end'] = 'End cannot be more than 12 hours from now.';
    return StepResult(errors: e);
  }

  /// Both names empty = skip. Otherwise first and last name are required.
  static StepResult validateContact(InteractionLog log) {
    final first = log.firstName.trim(), last = log.lastName.trim();
    if (first.isEmpty && last.isEmpty) return const StepResult(isEmpty: true);
    final e = <String, String>{};
    if (first.isEmpty) e['firstName'] = 'First name is required.';
    if (last.isEmpty) e['lastName'] = 'Last name is required.';
    final emailError = email(log.email);
    if (emailError != null) e['email'] = emailError;
    final phoneError = phone(log.phone);
    if (phoneError != null) e['phone'] = phoneError;
    return StepResult(errors: e);
  }

  /// All address fields empty = skip. ZIP, if set, must be 5 digits.
  static StepResult validateLocation(InteractionLog log) {
    final empty = log.addr1.trim().isEmpty &&
        log.city.trim().isEmpty &&
        log.state.trim().isEmpty &&
        log.zipcode.trim().isEmpty &&
        log.locationDescription.trim().isEmpty;
    if (empty) return const StepResult(isEmpty: true);
    final z = zip(log.zipcode);
    return StepResult(errors: z == null ? const {} : {'zipcode': z});
  }

  /// None selected = skip. "Other" needs text.
  static StepResult validateSupport(InteractionLog log) {
    if (log.supports.isEmpty) return const StepResult(isEmpty: true);
    final o = otherNeedsText(log.supports, log.otherSupport);
    return StepResult(errors: o == null ? const {} : {'otherSupport': o});
  }

  static StepResult validatePeople(InteractionLog log) {
    final e = <String, String>{};
    if (log.peopleHelped < 1) e['peopleHelped'] = 'At least 1 person.';
    if (log.peopleHelped > maxPeople) e['peopleHelped'] = 'At most $maxPeople.';
    if (log.peopleJoined < 0 || log.peopleJoined > maxPeople) e['peopleJoined'] = 'Enter 0 to $maxPeople.';
    return StepResult(errors: e);
  }

  static StepResult validateCareItems(InteractionLog log) {
    final empty = log.careItemsCount == 0 && log.careItemsText.trim().isEmpty;
    if (log.careItemsCount < 0) return const StepResult(errors: {'careItemsCount': 'Cannot be negative.'});
    return StepResult(isEmpty: empty);
  }

  /// An answer is required.
  static StepResult validatePerPerson(InteractionLog log) => log.wantsPerPersonDetails == null
      ? const StepResult(errors: {'answer': 'Choose Yes or No.'})
      : const StepResult();

  // ---- per-person steps (1..4) ----

  static StepResult validatePersonStep(int step, PersonInteraction p, {DateTime? now}) {
    final e = <String, String>{};
    switch (step) {
      case 1:
        if (p.firstName.trim().isEmpty) e['firstName'] = 'First name is required.';
        final z = zip(p.zip);
        if (z != null) e['zip'] = z;
        if (p.time != null && p.time!.isAfter((now ?? DateTime.now()).add(maxAhead))) {
          e['time'] = 'Time met cannot be more than 12 hours from now.';
        }
      case 2:
        final given = otherNeedsText(p.helpProvided, p.helpProvidedOther);
        if (given != null) e['other'] = given;
      case 3:
        final needed = otherNeedsText(p.furtherHelp, p.furtherHelpOther);
        if (needed != null) e['other'] = needed;
    }
    return StepResult(errors: e);
  }

  static bool isPersonStepSkippable(int step) => step == 2 || step == 3;

  // ---- field checks (empty optional values are valid) ----

  static String? email(String v) =>
      v.trim().isEmpty || _email.hasMatch(v.trim()) ? null : 'Enter a valid email, like name@example.com.';

  static String? phone(String v) {
    if (v.trim().isEmpty) return null;
    final cleaned = v.replaceAll(RegExp(r'[\s\-()]'), '');
    return _phone.hasMatch(cleaned) ? null : 'Enter the phone with country code, like +12125551234.';
  }

  static String? zip(String v) => v.trim().isEmpty || _zip.hasMatch(v.trim()) ? null : 'ZIP code must be 5 digits.';

  static String? otherNeedsText(Set<SupportType> types, String text) =>
      types.contains(SupportType.other) && text.trim().isEmpty ? 'Please describe what you provided.' : null;
}

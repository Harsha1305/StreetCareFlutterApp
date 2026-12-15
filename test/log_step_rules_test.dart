import 'package:flutter_test/flutter_test.dart';
import 'package:streetcare/features/interaction_log/domain/interaction_log.dart';
import 'package:streetcare/features/interaction_log/domain/log_step.dart';
import 'package:streetcare/features/interaction_log/domain/log_step_rules.dart';
import 'package:streetcare/features/interaction_log/domain/support_type.dart';

void main() {
  final now = DateTime(2026, 6, 1, 12);

  group('skippable', () {
    test('Q1 and Q7 cannot be skipped', () {
      expect(LogStepRules.isSkippable(LogStep.when), isFalse);
      expect(LogStepRules.isSkippable(LogStep.perPersonDetails), isFalse);
      for (final s in [LogStep.contact, LogStep.location, LogStep.support, LogStep.people, LogStep.careItems]) {
        expect(LogStepRules.isSkippable(s), isTrue, reason: s.name);
      }
    });
  });

  group('Q1 when', () {
    test('both times required', () {
      final r = LogStepRules.validateWhen(const InteractionLog(), now: now);
      expect(r.errors.keys, containsAll(['start', 'end']));
    });

    test('end must be after start', () {
      final r = LogStepRules.validateWhen(
        InteractionLog(start: now, end: now.subtract(const Duration(minutes: 5))),
        now: now,
      );
      expect(r.errors['end'], isNotNull);
    });

    test('no more than 12 hours ahead', () {
      final r = LogStepRules.validateWhen(
        InteractionLog(start: now.add(const Duration(hours: 13)), end: now.add(const Duration(hours: 14))),
        now: now,
      );
      expect(r.errors.keys, containsAll(['start', 'end']));
    });

    test('valid range passes', () {
      final r = LogStepRules.validateWhen(
        InteractionLog(start: now.subtract(const Duration(hours: 2)), end: now.subtract(const Duration(hours: 1))),
        now: now,
      );
      expect(r.isValid, isTrue);
    });
  });

  group('Q2 contact', () {
    test('both names empty counts as skip', () {
      final r = LogStepRules.validateContact(const InteractionLog());
      expect(r.isEmpty, isTrue);
      expect(r.isValid, isTrue);
    });

    test('one name needs the other', () {
      final r = LogStepRules.validateContact(const InteractionLog(firstName: 'Ana'));
      expect(r.errors['lastName'], isNotNull);
    });

    test('email and phone are checked when present', () {
      final r = LogStepRules.validateContact(
        const InteractionLog(firstName: 'Ana', lastName: 'Diaz', email: 'nope', phone: '5551234'),
      );
      expect(r.errors.keys, containsAll(['email', 'phone']));
    });
  });

  group('field checks', () {
    test('phone needs + and 7-15 digits; spaces and dashes are ignored', () {
      expect(LogStepRules.phone('+1 212-555-1234'), isNull);
      expect(LogStepRules.phone('2125551234'), isNotNull);
      expect(LogStepRules.phone(''), isNull);
    });

    test('zip is 5 digits', () {
      expect(LogStepRules.zip('10001'), isNull);
      expect(LogStepRules.zip('1000'), isNotNull);
      expect(LogStepRules.zip(''), isNull);
    });
  });

  group('Q3 to Q7', () {
    test('location all empty is skip; bad zip is an error', () {
      expect(LogStepRules.validateLocation(const InteractionLog()).isEmpty, isTrue);
      expect(LogStepRules.validateLocation(const InteractionLog(zipcode: '12')).errors['zipcode'], isNotNull);
    });

    test('support Other needs text', () {
      expect(LogStepRules.validateSupport(const InteractionLog()).isEmpty, isTrue);
      final r = LogStepRules.validateSupport(const InteractionLog(supports: {SupportType.other}));
      expect(r.errors['otherSupport'], isNotNull);
    });

    test('people helped is 1..999', () {
      expect(LogStepRules.validatePeople(const InteractionLog(peopleHelped: 0)).isValid, isFalse);
      expect(LogStepRules.validatePeople(const InteractionLog(peopleHelped: 1000)).isValid, isFalse);
      expect(LogStepRules.validatePeople(const InteractionLog(peopleHelped: 3)).isValid, isTrue);
    });

    test('Q7 needs an answer', () {
      expect(LogStepRules.validatePerPerson(const InteractionLog()).errors['answer'], isNotNull);
      expect(LogStepRules.validatePerPerson(const InteractionLog(wantsPerPersonDetails: false)).isValid, isTrue);
    });
  });

  group('person steps', () {
    test('step 1 needs a first name', () {
      final r = LogStepRules.validatePersonStep(1, const PersonInteraction(), now: now);
      expect(r.errors['firstName'], isNotNull);
    });

    test('steps 2 and 3 are skippable, 1 and 4 are not', () {
      expect([1, 2, 3, 4].map(LogStepRules.isPersonStepSkippable), [false, true, true, false]);
    });
  });
}

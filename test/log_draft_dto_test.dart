import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:streetcare/features/interaction_log/data/dto/log_draft_dto.dart';
import 'package:streetcare/features/interaction_log/data/interaction_log_data_sources.dart';
import 'package:streetcare/features/interaction_log/domain/interaction_log.dart';
import 'package:streetcare/features/interaction_log/domain/log_step.dart';
import 'package:streetcare/features/interaction_log/domain/support_type.dart';

void main() {
  test('draft survives a JSON round trip', () {
    final draft = InteractionLogDraft(
      log: InteractionLog(
        start: DateTime(2026, 5, 1, 9),
        end: DateTime(2026, 5, 1, 10),
        firstName: 'Ana',
        lastName: 'Diaz',
        city: 'Austin',
        supports: const {SupportType.foodAndDrinks, SupportType.other},
        otherSupport: 'Phone charger',
        peopleHelped: 2,
        wantsPerPersonDetails: true,
        people: [
          PersonInteraction(firstName: 'Sam', helpProvided: const {SupportType.clothes}, time: DateTime(2026, 5, 1, 9, 30)),
        ],
        isPublic: true,
      ),
      step: LogStep.support,
      statuses: const {LogStep.when: StepStatus.valid, LogStep.contact: StepStatus.skipped},
      isPristine: false,
    );

    final back = LogDraftDto.fromJson(jsonDecode(jsonEncode(LogDraftDto.toJson(draft))) as Map<String, dynamic>)!;

    expect(back.step, LogStep.support);
    expect(back.statuses, draft.statuses);
    expect(back.isPristine, isFalse);
    expect(back.log.start, draft.log.start);
    expect(back.log.supports, draft.log.supports);
    expect(back.log.otherSupport, 'Phone charger');
    expect(back.log.people.single.firstName, 'Sam');
    expect(back.log.people.single.helpProvided, {SupportType.clothes});
    expect(back.log.isPublic, isTrue);
  });

  test('supports are stored by key, not by label', () {
    final json = LogDraftDto.toJson(
      const InteractionLogDraft(log: InteractionLog(supports: {SupportType.foodAndDrinks})),
    );
    expect((json['log'] as Map)['supports'], ['foodAndDrinks']);
  });

  test('other versions are rejected', () {
    expect(LogDraftDto.fromJson({'version': 1, 'log': <String, dynamic>{}}), isNull);
  });

  test('the draft key is per user', () {
    expect(SecureDraftDS.keyFor('abc'), 'il_draft_json_abc');
    expect(SecureDraftDS.keyFor('abc'), isNot(SecureDraftDS.keyFor('xyz')));
  });
}

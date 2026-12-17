import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../shared/widgets/sc_inputs.dart';
import '../../../domain/log_step_rules.dart';
import '../log_form_view_model.dart';

/// Q5: people helped (1..999) and volunteers who joined.
class PeopleStep extends StatelessWidget {
  const PeopleStep({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LogFormViewModel>();
    final log = vm.log;
    final e = vm.state.errors;
    return Column(children: [
      ScCounter(
        label: 'People helped',
        value: log.peopleHelped,
        min: 1,
        max: LogStepRules.maxPeople,
        error: e['peopleHelped'],
        onChanged: (v) => vm.update((l) => l.copyWith(peopleHelped: v)),
      ),
      ScCounter(
        label: 'Volunteers who joined you',
        value: log.peopleJoined,
        max: LogStepRules.maxPeople,
        error: e['peopleJoined'],
        onChanged: (v) => vm.update((l) => l.copyWith(peopleJoined: v)),
      ),
    ]);
  }
}

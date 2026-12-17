import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../shared/widgets/sc_inputs.dart';
import '../../../domain/log_step_rules.dart';
import '../log_form_view_model.dart';

/// Q1: start and end of the interaction. Not skippable.
class WhenStep extends StatelessWidget {
  const WhenStep({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LogFormViewModel>();
    final log = vm.log;
    final e = vm.state.errors;
    final latest = DateTime.now().add(LogStepRules.maxAhead);
    return Column(children: [
      ScDateTimeField(
        label: 'Start',
        value: log.start,
        error: e['start'],
        lastDate: latest,
        onChanged: (v) => vm.update((l) => l.copyWith(start: v)),
      ),
      ScDateTimeField(
        label: 'End',
        value: log.end,
        error: e['end'],
        lastDate: latest,
        pickFrom: log.start, // the end is usually shortly after the start
        onChanged: (v) => vm.update((l) => l.copyWith(end: v)),
      ),
    ]);
  }
}

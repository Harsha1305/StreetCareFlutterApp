import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../shared/widgets/sc_inputs.dart';
import '../log_form_view_model.dart';

/// Q6: number of care items and what they were.
class CareItemsStep extends StatelessWidget {
  const CareItemsStep({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LogFormViewModel>();
    final log = vm.log;
    return Column(children: [
      ScCounter(
        label: 'Care items given',
        value: log.careItemsCount,
        error: vm.state.errors['careItemsCount'],
        onDecrement: () => vm.update((l) => l.copyWith(careItemsCount: l.careItemsCount - 1)),
        onIncrement: () => vm.update((l) => l.copyWith(careItemsCount: l.careItemsCount + 1)),
      ),
      ScTextField(
        label: 'Items (for example: water, socks, granola bars)',
        initialValue: log.careItemsText,
        maxLines: 3,
        onChanged: (v) => vm.update((l) => l.copyWith(careItemsText: v)),
      ),
    ]);
  }
}

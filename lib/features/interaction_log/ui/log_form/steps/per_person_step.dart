import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/theme/sc_colors.dart';
import '../../../../../shared/widgets/sc_inputs.dart';
import '../log_form_view_model.dart';

/// Q7: add details per person? Yes opens the person form / people list; No goes to consent.
class PerPersonStep extends StatelessWidget {
  const PerPersonStep({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LogFormViewModel>();
    final log = vm.log;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ScYesNo(value: log.wantsPerPersonDetails, error: vm.state.errors['answer'], onChanged: vm.answerPerPerson),
      if (log.wantsPerPersonDetails == false && log.people.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Text(
            '${log.people.length} person detail(s) already entered will not be submitted.',
            style: const TextStyle(color: ScColors.textSecondary),
          ),
        ),
    ]);
  }
}

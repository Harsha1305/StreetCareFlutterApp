import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../shared/widgets/sc_inputs.dart';
import '../log_form_view_model.dart';

/// Q4: support provided. None selected = skip; "Other" needs text.
class SupportStep extends StatelessWidget {
  const SupportStep({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LogFormViewModel>();
    final log = vm.log;
    return ScSupportChecklist(
      selected: log.supports,
      otherText: log.otherSupport,
      otherError: vm.state.errors['otherSupport'],
      onToggle: (t, on) => vm.update((l) => l.copyWith(
            supports: on ? {...l.supports, t} : ({...l.supports}..remove(t)),
          )),
      onOtherChanged: (v) => vm.update((l) => l.copyWith(otherSupport: v)),
    );
  }
}

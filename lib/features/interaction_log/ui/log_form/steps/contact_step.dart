import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../shared/widgets/sc_inputs.dart';
import '../log_form_view_model.dart';

/// Q2: volunteer's name, email, phone. Both names empty = skip.
class ContactStep extends StatelessWidget {
  const ContactStep({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LogFormViewModel>();
    final log = vm.log;
    final e = vm.state.errors;
    return Column(children: [
      ScTextField(
        label: 'First name',
        initialValue: log.firstName,
        error: e['firstName'],
        onChanged: (v) => vm.update((l) => l.copyWith(firstName: v)),
      ),
      ScTextField(
        label: 'Last name',
        initialValue: log.lastName,
        error: e['lastName'],
        onChanged: (v) => vm.update((l) => l.copyWith(lastName: v)),
      ),
      ScTextField(
        label: 'Email (optional)',
        initialValue: log.email,
        error: e['email'],
        keyboardType: TextInputType.emailAddress,
        onChanged: (v) => vm.update((l) => l.copyWith(email: v)),
      ),
      ScTextField(
        label: 'Phone with country code (optional)',
        initialValue: log.phone,
        error: e['phone'],
        keyboardType: TextInputType.phone,
        onChanged: (v) => vm.update((l) => l.copyWith(phone: v)),
      ),
    ]);
  }
}

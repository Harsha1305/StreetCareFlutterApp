import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../shared/widgets/sc_inputs.dart';
import '../log_form_view_model.dart';

/// Q3: address of the interaction. All empty = skip.
class LocationStep extends StatelessWidget {
  const LocationStep({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LogFormViewModel>();
    final log = vm.log;
    final e = vm.state.errors;
    return Column(children: [
      ScTextField(
        label: 'Street address',
        initialValue: log.addr1,
        onChanged: (v) => vm.update((l) => l.copyWith(addr1: v)),
      ),
      ScTextField(
        label: 'City',
        initialValue: log.city,
        onChanged: (v) => vm.update((l) => l.copyWith(city: v)),
      ),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: ScTextField(
            label: 'State',
            initialValue: log.state,
            onChanged: (v) => vm.update((l) => l.copyWith(state: v)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ScTextField(
            label: 'ZIP code',
            initialValue: log.zipcode,
            error: e['zipcode'],
            keyboardType: TextInputType.number,
            maxLength: 5,
            onChanged: (v) => vm.update((l) => l.copyWith(zipcode: v)),
          ),
        ),
      ]),
      ScTextField(
        label: 'Describe the spot (landmark, cross streets)',
        initialValue: log.locationDescription,
        maxLines: 3,
        onChanged: (v) => vm.update((l) => l.copyWith(locationDescription: v)),
      ),
    ]);
  }
}

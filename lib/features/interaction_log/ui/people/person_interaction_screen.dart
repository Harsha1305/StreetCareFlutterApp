import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../shared/widgets/sc_dialogs.dart';
import '../../../../shared/widgets/sc_inputs.dart';
import '../../../../shared/widgets/sc_question_scaffold.dart';
import '../../domain/log_nav.dart';
import '../../domain/log_step_rules.dart';
import '../log_nav_handler.dart';
import 'person_interaction_view_model.dart';

/// `/log/new/people/:index`: 4 questions about one person.
class PersonInteractionScreen extends StatelessWidget {
  const PersonInteractionScreen({super.key});

  static const _titles = [
    'Who did you help, and where?',
    'What help did you give them?',
    'What further help do they need?',
    'Follow-up and notes',
  ];

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PersonInteractionViewModel>();
    // No open flow (submitted, or released): the router's redirect sends deep links to /log/new.
    if (!vm.hasDraft) return const Scaffold(body: SizedBox.shrink());
    final s = vm.state;

    Future<void> go(Future<LogNav> f) async {
      final nav = await f;
      if (context.mounted) handleLogNav(context, nav);
    }

    // Back on step 1 leaves this person: ask before throwing away what was entered.
    Future<void> back() async {
      if (s.step == 1 && vm.hasChanges) {
        final discard = await showScConfirm(
          context,
          title: vm.isNew ? 'Discard this person?' : 'Discard your changes?',
          message: 'What you entered for this person will not be saved.',
          confirmLabel: 'Discard',
          cancelLabel: 'Keep Editing',
          destructive: true,
        );
        if (discard != true || !context.mounted) return;
      }
      handleLogNav(context, vm.previous());
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back();
      },
      child: ScQuestionScaffold(
        stepNumber: s.step,
        total: PersonInteractionViewModel.stepCount,
        title: _titles[s.step - 1],
        subtitle: s.step == 1 ? 'First name is required. Use a nickname if you prefer.' : null,
        canSkip: vm.canSkip,
        canGoBack: true,
        nextLabel: s.step == PersonInteractionViewModel.stepCount ? 'Save Person' : 'Next',
        busy: s.isBusy,
        onBack: back,
        onNext: () => go(vm.next()),
        onSkip: () => go(vm.skip()),
        onPrevious: back,
        child: KeyedSubtree(key: ValueKey(s.step), child: _body(vm)),
      ),
    );
  }

  Widget _body(PersonInteractionViewModel vm) {
    final p = vm.state.person;
    final e = vm.state.errors;
    switch (vm.state.step) {
      case 1:
        return Column(children: [
          ScTextField(
            label: 'First name or nickname',
            initialValue: p.firstName,
            error: e['firstName'],
            onChanged: (v) => vm.update((x) => x.copyWith(firstName: v)),
          ),
          ScTextField(
            label: 'Last name (optional)',
            initialValue: p.lastName,
            onChanged: (v) => vm.update((x) => x.copyWith(lastName: v)),
          ),
          ScTextField(
            label: 'Location or landmark',
            initialValue: p.locationLandmark,
            onChanged: (v) => vm.update((x) => x.copyWith(locationLandmark: v)),
          ),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: ScTextField(
                label: 'State',
                initialValue: p.state,
                onChanged: (v) => vm.update((x) => x.copyWith(state: v)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ScTextField(
                label: 'ZIP code',
                initialValue: p.zip,
                error: e['zip'],
                maxLength: 5,
                keyboardType: TextInputType.number,
                onChanged: (v) => vm.update((x) => x.copyWith(zip: v)),
              ),
            ),
          ]),
          ScDateTimeField(
            label: 'Time you met',
            value: p.time,
            error: e['time'],
            lastDate: DateTime.now().add(LogStepRules.maxAhead),
            onChanged: (v) => vm.update((x) => x.copyWith(time: v)),
          ),
        ]);
      case 2:
        return ScSupportChecklist(
          selected: p.helpProvided,
          otherText: p.helpProvidedOther,
          otherError: e['other'],
          onToggle: (t, on) => vm.update((x) => x.copyWith(
                helpProvided: on ? {...x.helpProvided, t} : ({...x.helpProvided}..remove(t)),
              )),
          onOtherChanged: (v) => vm.update((x) => x.copyWith(helpProvidedOther: v)),
        );
      case 3:
        return ScSupportChecklist(
          selected: p.furtherHelp,
          otherText: p.furtherHelpOther,
          otherError: e['other'],
          onToggle: (t, on) => vm.update((x) => x.copyWith(
                furtherHelp: on ? {...x.furtherHelp, t} : ({...x.furtherHelp}..remove(t)),
              )),
          onOtherChanged: (v) => vm.update((x) => x.copyWith(furtherHelpOther: v)),
        );
      default:
        return Column(children: [
          ScDateTimeField(
            label: 'Follow-up date (optional)',
            value: p.followUp,
            onChanged: (v) => vm.update((x) => x.copyWith(followUp: v)),
          ),
          ScTextField(
            label: 'Anything else we should know?',
            initialValue: p.details,
            maxLines: 4,
            maxLength: 500,
            onChanged: (v) => vm.update((x) => x.copyWith(details: v)),
          ),
        ]);
    }
  }
}

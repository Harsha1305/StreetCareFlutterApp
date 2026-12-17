import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../shared/widgets/sc_dialogs.dart';
import '../../../../shared/widgets/sc_question_scaffold.dart';
import '../../domain/log_nav.dart';
import '../../domain/log_step.dart';
import '../log_nav_handler.dart';
import 'log_form_view_model.dart';
import 'steps/care_items_step.dart';
import 'steps/contact_step.dart';
import 'steps/location_step.dart';
import 'steps/people_step.dart';
import 'steps/per_person_step.dart';
import 'steps/support_step.dart';
import 'steps/when_step.dart';

/// The 7-question Interaction Log form (`/log/new?step=n`).
/// One screen, one step widget per question; the ViewModel decides the order.
class LogFormScreen extends StatefulWidget {
  const LogFormScreen({super.key, this.requestedStep});

  /// From `?step=n`. Null = wherever the draft is.
  final LogStep? requestedStep;

  @override
  State<LogFormScreen> createState() => _LogFormScreenState();
}

class _LogFormScreenState extends State<LogFormScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  @override
  void didUpdateWidget(LogFormScreen old) {
    super.didUpdateWidget(old);
    final s = widget.requestedStep;
    if (s == null || s == old.requestedStep) return;
    // didUpdateWidget runs during build: change the ViewModel after this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<LogFormViewModel>().goToStepSilently(s);
    });
  }

  Future<void> _open() async {
    final vm = context.read<LogFormViewModel>();
    final prompt = await vm.init();
    if (!mounted) return;
    switch (prompt) {
      case DraftPrompt.none:
        break;
      case DraftPrompt.resume:
        final resume = await showScConfirm(
          context,
          title: 'Resume previous session?',
          message: 'You have an unfinished interaction log. Continue where you left off, or start a new one?',
          confirmLabel: 'Continue Draft',
          cancelLabel: 'Start Fresh',
          dismissible: false,
        );
        resume == true ? await vm.continueDraft() : await vm.startFresh();
      case DraftPrompt.welcome:
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (c) => AlertDialog(
            title: const Text('Thanks for helping out!'),
            content: const Text(
              'Logging your interaction takes about 2 minutes. Only the questions marked required '
              'must be answered; you can skip the rest.',
            ),
            actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
          ),
        );
        await vm.startFresh();
    }
    final s = widget.requestedStep;
    if (s != null && prompt == DraftPrompt.none) vm.goToStepSilently(s);
  }

  Future<void> _confirmLeave(LogFormViewModel vm) async {
    final leave = await showScConfirm(
      context,
      title: 'Leave form?',
      message: vm.clearsOnExit
          ? 'Your answers will be discarded.'
          : 'Your answers are saved on this device. You can continue later.',
      confirmLabel: vm.clearsOnExit ? 'Discard & Exit' : 'Save & Exit',
      cancelLabel: 'Keep Editing',
      destructive: vm.clearsOnExit,
    );
    if (leave != true) return;
    final nav = await vm.leave();
    if (mounted) handleLogNav(context, nav);
  }

  Future<void> _go(Future<LogNav> action) async {
    final nav = await action;
    if (mounted) handleLogNav(context, nav);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LogFormViewModel>();
    if (!vm.state.isReady || vm.draft == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final step = vm.step;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        vm.canGoBack ? _go(vm.previous()) : _confirmLeave(vm);
      },
      child: ScQuestionScaffold(
        stepNumber: step.number,
        total: LogStep.count,
        title: _title(step),
        subtitle: _subtitle(step),
        statuses: vm.statuses,
        onDotTap: (n) => _go(vm.goToStep(LogStep.fromNumber(n))),
        canSkip: vm.canSkip,
        canGoBack: vm.canGoBack,
        busy: vm.state.isBusy,
        onBack: () => _confirmLeave(vm),
        onNext: () => _go(vm.next()),
        onSkip: () => _go(vm.skip()),
        onPrevious: () => _go(vm.previous()),
        child: KeyedSubtree(
          key: ValueKey(step),
          child: switch (step) {
            LogStep.when => const WhenStep(),
            LogStep.contact => const ContactStep(),
            LogStep.location => const LocationStep(),
            LogStep.support => const SupportStep(),
            LogStep.people => const PeopleStep(),
            LogStep.careItems => const CareItemsStep(),
            LogStep.perPersonDetails => const PerPersonStep(),
          },
        ),
      ),
    );
  }

  static String _title(LogStep s) => switch (s) {
        LogStep.when => 'When did the interaction happen?',
        LogStep.contact => 'Your contact details',
        LogStep.location => 'Where did it happen?',
        LogStep.support => 'What support did you provide?',
        LogStep.people => 'How many people did you help?',
        LogStep.careItems => 'How many care items did you give out?',
        LogStep.perPersonDetails => 'Add details for each person you helped?',
      };

  static String? _subtitle(LogStep s) => switch (s) {
        LogStep.when => 'Required.',
        LogStep.contact => 'Optional. Prefilled from your profile; never shown publicly.',
        LogStep.location => 'Optional. Only the city and state appear on the public log.',
        LogStep.support => 'Optional. Choose all that apply.',
        LogStep.people => null,
        LogStep.careItems => 'Optional. List items separated by commas.',
        LogStep.perPersonDetails => 'Required. Details help us follow up on further needs.',
      };
}

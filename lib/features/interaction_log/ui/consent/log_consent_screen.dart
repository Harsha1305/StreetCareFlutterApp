import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/routes.dart';
import '../../../../core/theme/sc_colors.dart';
import '../../../../shared/widgets/sc_dialogs.dart';
import '../log_nav_handler.dart';
import 'log_consent_view_model.dart';

/// `/log/new/consent`: choose whether the log is public, then submit.
class LogConsentScreen extends StatelessWidget {
  const LogConsentScreen({super.key});

  Future<void> _submit(BuildContext context, LogConsentViewModel vm) async {
    final r = await vm.submit();
    if (!context.mounted) return;
    switch (r) {
      case Submitted(:final queued):
        context.go(queued ? Routes.logSubmittedQueued : Routes.logSubmitted);
      case NothingToSubmit():
        showScSnack(context, 'Nothing to submit yet. Answer at least one question first.');
      case SubmitFailed() || SubmitIgnored():
        break; // a failure is shown under the switch
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LogConsentViewModel>();
    // No open flow (submitted, or released): the router's redirect sends deep links to /log/new.
    if (vm.draft == null) return const Scaffold(body: SizedBox.shrink());
    final busy = vm.state.isSubmitting;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) handleLogNav(context, vm.previous());
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Back',
            onPressed: busy ? null : () => handleLogNav(context, vm.previous()),
          ),
          title: const Text('Almost done'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Share this interaction?',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            const Text(
              'Public logs appear on the Interaction Log tab after review, showing only your name, '
              'role, date, city and state, the number of people helped, items donated and support types. '
              'Contact details and the people you helped are never shown.',
              style: TextStyle(color: ScColors.textSecondary),
            ),
            const SizedBox(height: 20),
            Card(
              child: SwitchListTile(
                value: vm.isPublic,
                onChanged: busy ? null : vm.toggleConsent,
                title: const Text('Share publicly'),
                subtitle: const Text('Off = only you and StreetCare staff can see it.'),
              ),
            ),
            if (vm.state.error != null) ...[
              const SizedBox(height: 16),
              Text(vm.state.error!, style: const TextStyle(color: ScColors.error)),
            ],
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: FilledButton(
              onPressed: busy ? null : () => _submit(context, vm),
              child: busy
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Submit'),
            ),
          ),
        ),
      ),
    );
  }
}

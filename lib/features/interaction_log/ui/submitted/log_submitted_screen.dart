import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../core/theme/sc_colors.dart';

/// `/log/submitted`: shown after a successful submit. The draft is already cleared.
class LogSubmittedScreen extends StatelessWidget {
  const LogSubmittedScreen({super.key, this.queued = false});

  /// Submitted offline: the log waits on the phone until the connection returns.
  final bool queued;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.logs);
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                const Icon(Icons.check_circle, color: ScColors.yellow, size: 88),
                const SizedBox(height: 20),
                Text(queued ? 'Saved!' : 'Completed!',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Text(
                  queued
                      ? "Thank you for helping. You're offline, so your log is saved on this phone "
                          "and will be sent automatically when you're back online. "
                          "You don't need to submit it again."
                      : 'Thank you for helping. Public logs are reviewed before they appear, '
                          'which can take up to four business days.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: ScColors.textSecondary),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () => context.go(Routes.logNew),
                  child: const Text('Add Another Interaction'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => context.go(Routes.logs),
                  child: const Text('Back to Interaction Log'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

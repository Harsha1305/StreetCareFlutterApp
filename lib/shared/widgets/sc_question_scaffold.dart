import 'package:flutter/material.dart';

import '../../core/theme/sc_colors.dart';
import '../../features/interaction_log/domain/log_step.dart';

/// Shared frame for every question page (replaces BaseILQuestionFragment):
/// close/back arrow, optional 7 dots, "Question n/total", title, scrollable body,
/// and a Previous / Next row with a stable height. Skip sits in the app bar.
class ScQuestionScaffold extends StatelessWidget {
  const ScQuestionScaffold({
    super.key,
    required this.stepNumber,
    required this.total,
    required this.title,
    required this.child,
    required this.onBack,
    this.subtitle,
    this.statuses,
    this.onDotTap,
    this.canSkip = true,
    this.canGoBack = true,
    this.showNext = true,
    this.nextLabel = 'Next',
    this.busy = false,
    this.onNext,
    this.onSkip,
    this.onPrevious,
  });

  final int stepNumber;
  final int total;
  final String title;
  final String? subtitle;
  final Widget child;

  /// App-bar back arrow ("Leave form?" on the main form).
  final VoidCallback onBack;

  /// Shown as 7 tappable dots when not null.
  final List<StepStatus>? statuses;
  final ValueChanged<int>? onDotTap;

  final bool canSkip;
  final bool canGoBack;
  final bool showNext;
  final String nextLabel;
  final bool busy;
  final VoidCallback? onNext;
  final VoidCallback? onSkip;
  final VoidCallback? onPrevious;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), tooltip: 'Back', onPressed: onBack),
        title: const Text('Interaction Log'),
        actions: [
          if (canSkip) TextButton(onPressed: busy ? null : onSkip, child: const Text('Skip')),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (statuses != null)
              ScStepProgress(current: stepNumber, statuses: statuses!, onTap: busy ? null : onDotTap),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  Text('Question $stepNumber/$total',
                      style: const TextStyle(color: ScColors.yellow, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text(title,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 6),
                    Text(subtitle!, style: const TextStyle(color: ScColors.textSecondary)),
                  ],
                  const SizedBox(height: 20),
                  child,
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                height: 48,
                child: Row(
                  children: [
                    if (canGoBack)
                      Expanded(
                        child: OutlinedButton(onPressed: busy ? null : onPrevious, child: const Text('Previous')),
                      ),
                    if (canGoBack && showNext) const SizedBox(width: 12),
                    if (showNext)
                      Expanded(child: FilledButton(onPressed: busy ? null : onNext, child: Text(nextLabel))),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 7 tappable dots. Yellow pill = current, filled = done, grey = skipped, outline = not visited.
class ScStepProgress extends StatelessWidget {
  const ScStepProgress({super.key, required this.current, required this.statuses, this.onTap});

  final int current;
  final List<StepStatus> statuses;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 1; i <= statuses.length; i++)
            Semantics(
              button: true,
              label: 'Go to question $i',
              child: InkResponse(
                onTap: onTap == null ? null : () => onTap!(i),
                radius: 18,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: i == current ? 22 : 10,
                    height: 10,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(5),
                      color: i == current
                          ? ScColors.yellow
                          : switch (statuses[i - 1]) {
                              StepStatus.valid => ScColors.yellowLight.withValues(alpha: 0.7),
                              StepStatus.skipped => ScColors.textSecondary,
                              _ => Colors.transparent,
                            },
                      border: Border.all(color: i == current ? ScColors.yellow : ScColors.textSecondary),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

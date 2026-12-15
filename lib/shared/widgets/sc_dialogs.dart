import 'package:flutter/material.dart';

import '../../core/theme/sc_colors.dart';

/// Two-button dialog. Returns true for [confirmLabel], false for [cancelLabel],
/// null if dismissed (only possible when [dismissible] is true).
Future<bool?> showScConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  bool dismissible = true,
  bool destructive = false,
}) =>
    showDialog<bool>(
      context: context,
      barrierDismissible: dismissible,
      builder: (c) => PopScope(
        canPop: dismissible,
        child: AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(cancelLabel)),
            destructive
                ? TextButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(confirmLabel, style: const TextStyle(color: ScColors.error)),
                  )
                : FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(confirmLabel)),
          ],
        ),
      ),
    );

class ScEmptyState extends StatelessWidget {
  const ScEmptyState({super.key, required this.message, this.icon = Icons.inbox_outlined});
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 40, color: ScColors.textSecondary),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: ScColors.textSecondary)),
        ]),
      );
}

void showScSnack(BuildContext context, String message) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/sc_colors.dart';
import '../../features/auth/domain/app_user.dart';
import '../../features/interaction_log/domain/public_log_card.dart';

Color roleColor(UserRole r) => switch (r) {
      UserRole.chapterLeader => ScColors.chapterLeader,
      UserRole.hubLeader => ScColors.hubLeader,
      UserRole.chapterMember => ScColors.chapterMember,
      UserRole.accountHolder => ScColors.accountHolder,
    };

class ScRoleBadge extends StatelessWidget {
  const ScRoleBadge({super.key, required this.role});
  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final c = roleColor(role);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.withValues(alpha: 0.6)),
      ),
      child: Text(role.label, style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

class ScRoleLegend extends StatelessWidget {
  const ScRoleLegend({super.key});

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 8, runSpacing: 6, children: [for (final r in UserRole.values) ScRoleBadge(role: r)]);
}

/// One log card: name, role, date, city, people helped, items donated, tag chips.
class ScLogCard extends StatelessWidget {
  const ScLogCard({super.key, required this.card, this.onFlag, this.showStatus = false});

  final PublicLogCard card;
  final VoidCallback? onFlag;
  final bool showStatus;

  static final _dateFormat = DateFormat('MM/dd/yyyy · h:mm a');

  @override
  Widget build(BuildContext context) {
    final date = card.date == null ? '' : _dateFormat.format(card.date!);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(card.authorName,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                ScRoleBadge(role: card.authorRole),
              ]),
            ),
            if (showStatus) _StatusChip(status: card.status, isPublic: card.isPublic),
            if (onFlag != null)
              IconButton(
                tooltip: 'Flag this log',
                icon: const Icon(Icons.flag_outlined, color: ScColors.textSecondary),
                onPressed: onFlag,
              ),
          ]),
          const SizedBox(height: 10),
          Text([date, card.place].where((s) => s.isNotEmpty).join('  ·  '),
              style: const TextStyle(color: ScColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 12),
          Row(children: [
            _Metric(label: 'People helped', value: card.peopleHelped),
            const SizedBox(width: 24),
            _Metric(label: 'Items donated', value: card.itemsDonated),
          ]),
          if (card.tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final t in card.tags)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: ScColors.screen,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: ScColors.border),
                  ),
                  child: Text(t, style: const TextStyle(fontSize: 12)),
                ),
            ]),
          ],
        ]),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$value', style: const TextStyle(color: ScColors.yellow, fontSize: 20, fontWeight: FontWeight.w800)),
        Text(label, style: const TextStyle(color: ScColors.textSecondary, fontSize: 12)),
      ]);
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status, required this.isPublic});
  final String status;
  final bool isPublic;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'approved' => (isPublic ? 'Published' : 'Private', ScColors.chapterLeader),
      'rejected' => ('Rejected', ScColors.error),
      'pending' => ('Pending', ScColors.accountHolder),
      _ => (isPublic ? 'Pending' : 'Private', ScColors.textSecondary),
    };
    return Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), border: Border.all(color: color)),
      child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

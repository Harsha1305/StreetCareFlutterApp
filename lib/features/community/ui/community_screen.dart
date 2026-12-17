import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/sc_colors.dart';
import '../../../shared/widgets/sc_dialogs.dart';
import '../domain/community.dart';
import 'community_view_model.dart';

final _date = DateFormat('EEE, MMM d · h:mm a');

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<CommunityViewModel>().load());
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CommunityViewModel>();
    final s = vm.state;
    final stats = s.stats;

    // What the selected tab shows: its error flag, its cards and its empty message.
    final (failed, items, emptyMessage, emptyIcon) = switch (s.tab) {
      CommunityTab.wantToHelp => (
          s.eventsFailed,
          [for (final e in s.events) _EventCard(e)],
          'No upcoming outreaches.',
          Icons.event_busy,
        ),
      CommunityTab.needHelp => (
          s.requestsFailed,
          [for (final r in s.requests) _RequestCard(r)],
          'No help requests right now.',
          Icons.volunteer_activism,
        ),
      CommunityTab.activity => (
          false,
          [for (final a in s.activity) _ActivityTile(a)],
          'No recent activity yet.',
          Icons.timeline,
        ),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Community')),
      body: RefreshIndicator(
        onRefresh: vm.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (stats != null) ...[
              Row(children: [
                _Stat(label: 'Volunteers', value: stats.volunteers),
                _Stat(label: 'Outreaches', value: stats.outreaches),
                _Stat(label: 'People helped', value: stats.peopleHelped),
              ]),
              const SizedBox(height: 16),
            ],
            SegmentedButton<CommunityTab>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: CommunityTab.wantToHelp, label: Text('Want to Help')),
                ButtonSegment(value: CommunityTab.needHelp, label: Text('Need Help')),
                ButtonSegment(value: CommunityTab.activity, label: Text('Activity')),
              ],
              selected: {s.tab},
              onSelectionChanged: (v) => vm.selectTab(v.first),
            ),
            const SizedBox(height: 16),
            if (s.isLoading && items.isEmpty)
              const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator()))
            else if (failed)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text("Couldn't load this list. Pull to retry.", style: TextStyle(color: ScColors.error)),
              )
            else if (items.isEmpty)
              ScEmptyState(message: emptyMessage, icon: emptyIcon),
            ...items,
          ],
        ),
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard(this.event);
  final OutreachEvent event;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          title: Text(event.title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text([
            if (event.start != null) _date.format(event.start!),
            event.place,
            if (event.totalSlots > 0) '${event.spotsLeft} of ${event.totalSlots} spots left',
          ].where((x) => x.isNotEmpty).join('\n')),
          isThreeLine: true,
        ),
      );
}

class _RequestCard extends StatelessWidget {
  const _RequestCard(this.request);
  final CommunityHelpRequest request;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          title: Text(request.title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(
            [request.place, request.description].where((x) => x.isNotEmpty).join('\n'),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: request.status.isEmpty ? null : Text(request.status, style: const TextStyle(fontSize: 12)),
        ),
      );
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile(this.item);
  final ActivityItem item;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: const Icon(Icons.bolt, color: ScColors.yellow),
        title: Text(item.text),
        subtitle: item.at == null ? null : Text(_date.format(item.at!)),
      );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final int value;

  static final _compact = NumberFormat.compact();

  @override
  Widget build(BuildContext context) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Column(children: [
              Text(_compact.format(value),
                  style: const TextStyle(color: ScColors.yellow, fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: ScColors.textSecondary, fontSize: 12)),
            ]),
          ),
        ),
      );
}

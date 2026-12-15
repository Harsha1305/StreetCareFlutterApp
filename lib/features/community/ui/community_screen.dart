import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/sc_colors.dart';
import '../../../shared/widgets/sc_dialogs.dart';
import 'community_view_model.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  static final _date = DateFormat('EEE, MMM d · h:mm a');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<CommunityViewModel>().load());
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CommunityViewModel>();
    final s = vm.state;
    return Scaffold(
      appBar: AppBar(title: const Text('Community')),
      body: RefreshIndicator(
        onRefresh: vm.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (s.stats != null)
              Row(children: [
                _Stat(label: 'Volunteers', value: s.stats!.volunteers),
                _Stat(label: 'Outreaches', value: s.stats!.outreaches),
                _Stat(label: 'People helped', value: s.stats!.peopleHelped),
              ]),
            if (s.stats != null) const SizedBox(height: 16),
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
            if (s.isLoading && s.events.isEmpty && s.requests.isEmpty)
              const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator())),
            if (s.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(s.error!, style: const TextStyle(color: ScColors.error)),
              ),
            ...switch (s.tab) {
              CommunityTab.wantToHelp => s.events.isEmpty && !s.isLoading
                  ? [const ScEmptyState(message: 'No upcoming outreaches.', icon: Icons.event_busy)]
                  : [
                      for (final e in s.events)
                        Card(
                          child: ListTile(
                            title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text([
                              if (e.start != null) _date.format(e.start!),
                              e.place,
                              if (e.totalSlots > 0) '${e.spotsLeft} of ${e.totalSlots} spots left',
                            ].where((x) => x.isNotEmpty).join('\n')),
                            isThreeLine: true,
                          ),
                        ),
                    ],
              CommunityTab.needHelp => s.requests.isEmpty && !s.isLoading
                  ? [const ScEmptyState(message: 'No help requests right now.', icon: Icons.volunteer_activism)]
                  : [
                      for (final r in s.requests)
                        Card(
                          child: ListTile(
                            title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text(
                              [r.place, r.description].where((x) => x.isNotEmpty).join('\n'),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: r.status.isEmpty ? null : Text(r.status, style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                    ],
              CommunityTab.activity => s.activity.isEmpty
                  ? [const ScEmptyState(message: 'No recent activity yet.', icon: Icons.timeline)]
                  : [
                      for (final a in s.activity)
                        ListTile(
                          leading: const Icon(Icons.bolt, color: ScColors.yellow),
                          title: Text(a.text),
                          subtitle: a.at == null ? null : Text(_date.format(a.at!)),
                        ),
                    ],
            },
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Column(children: [
              Text(NumberFormat.compact().format(value),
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

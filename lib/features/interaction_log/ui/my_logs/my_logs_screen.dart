import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/sc_colors.dart';
import '../../../../shared/widgets/sc_dialogs.dart';
import '../../../../shared/widgets/sc_log_card.dart';
import 'my_logs_view_model.dart';

/// `/logs/mine`: own logs, public and private, with Pending / Published / Private status.
class MyLogsScreen extends StatefulWidget {
  const MyLogsScreen({super.key});

  @override
  State<MyLogsScreen> createState() => _MyLogsScreenState();
}

class _MyLogsScreenState extends State<MyLogsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<MyLogsViewModel>().load());
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MyLogsViewModel>();
    final s = vm.state;
    return Scaffold(
      appBar: AppBar(title: Text('My Interaction Logs (${s.items.length})')),
      body: RefreshIndicator(
        onRefresh: vm.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (s.isLoading && s.items.isEmpty)
              const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator())),
            if (s.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(s.error!, style: const TextStyle(color: ScColors.error)),
              ),
            if (!s.isLoading && s.error == null && s.items.isEmpty)
              const ScEmptyState(message: "You haven't logged an interaction yet."),
            for (final c in s.items)
              Padding(padding: const EdgeInsets.only(bottom: 12), child: ScLogCard(card: c, showStatus: true)),
          ],
        ),
      ),
    );
  }
}

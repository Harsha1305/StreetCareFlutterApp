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

    // Shown above the cards: a spinner, the error, or the empty message.
    Widget? message;
    if (s.isLoading && s.items.isEmpty) {
      message = const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator()));
    } else if (s.error != null) {
      message = Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(s.error!, style: const TextStyle(color: ScColors.error)),
      );
    } else if (!s.isLoading && s.items.isEmpty) {
      message = const ScEmptyState(message: "You haven't logged an interaction yet.");
    }
    final offset = message == null ? 0 : 1;

    return Scaffold(
      appBar: AppBar(title: Text('My Interaction Logs (${s.items.length})')),
      body: RefreshIndicator(
        onRefresh: vm.load,
        // Built lazily: only the cards on screen are laid out.
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          itemCount: offset + s.items.length,
          itemBuilder: (_, i) => i < offset
              ? message!
              : Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ScLogCard(card: s.items[i - offset], showStatus: true),
                ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/routes.dart';
import '../../../../core/theme/sc_colors.dart';
import '../../../../shared/widgets/sc_dialogs.dart';
import '../../../../shared/widgets/sc_log_card.dart';
import '../../../session/ui/session_view_model.dart';
import '../../domain/public_log_card.dart';
import 'public_logs_view_model.dart';

/// `/logs`: "Interaction Logs (n)", role legend, search, cards, FAB to add a log.
class PublicLogsScreen extends StatefulWidget {
  const PublicLogsScreen({super.key});

  @override
  State<PublicLogsScreen> createState() => _PublicLogsScreenState();
}

class _PublicLogsScreenState extends State<PublicLogsScreen> {
  final _scroll = ScrollController();
  final _search = TextEditingController(); // keeps the text when the field scrolls out of view

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 400) context.read<PublicLogsViewModel>().loadMore();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<PublicLogsViewModel>().load());
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _onFab(PublicLogsViewModel vm) async {
    switch (vm.onFab()) {
      case LogFabAction.openForm:
        context.go(Routes.logNew);
      case LogFabAction.loginRequired:
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Login Required'),
            content: const Text('Please sign in to log an interaction.'),
            actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
          ),
        );
        if (mounted) context.go(Routes.profile);
    }
  }

  Future<void> _flag(PublicLogsViewModel vm, PublicLogCard card) async {
    final ok = await showScConfirm(
      context,
      title: 'Flag this log?',
      message: 'Flag logs that look wrong or share private details. Our team will review it.',
      confirmLabel: 'Flag',
      cancelLabel: 'Cancel',
    );
    if (ok != true) return;
    final msg = await vm.flag(card);
    if (mounted) showScSnack(context, msg);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PublicLogsViewModel>();
    // Watched so the buttons update when the user signs in or out on another tab.
    final signedIn = context.select<SessionViewModel, bool>((s) => s.isSignedIn);
    final s = vm.state;
    final cards = s.visible;
    return Scaffold(
      appBar: AppBar(
        title: Text('Interaction Logs (${s.items.length})'),
        actions: [
          if (signedIn) TextButton(onPressed: () => context.go(Routes.myLogs), child: const Text('View My Logs')),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _onFab(vm),
        icon: const Icon(Icons.add),
        label: const Text('Log Interaction'),
      ),
      body: RefreshIndicator(
        onRefresh: vm.load,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              sliver: SliverList.list(children: [
                TextField(
                  controller: _search,
                  onChanged: vm.setQuery,
                  decoration: const InputDecoration(
                    hintText: 'Search by name, city or support',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 12),
                const ScRoleLegend(),
                if (s.isLoading && s.items.isEmpty)
                  const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator())),
                if (s.error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(s.error!, textAlign: TextAlign.center, style: const TextStyle(color: ScColors.error)),
                  ),
                if (!s.isLoading && s.error == null && cards.isEmpty)
                  ScEmptyState(message: s.query.isEmpty ? 'No public logs yet.' : 'No logs match "${s.query}".'),
              ]),
            ),
            // Built lazily: only the cards on screen are laid out.
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList.builder(
                itemCount: cards.length,
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ScLogCard(card: cards[i], onFlag: signedIn ? () => _flag(vm, cards[i]) : null),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.only(bottom: 96),
              sliver: SliverToBoxAdapter(
                child: s.isLoadingMore
                    ? const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))
                    : s.loadMoreFailed
                        ? Center(
                            child: TextButton.icon(
                              onPressed: () => vm.loadMore(retry: true),
                              icon: const Icon(Icons.refresh),
                              label: const Text("Couldn't load more. Retry"),
                            ),
                          )
                        : const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

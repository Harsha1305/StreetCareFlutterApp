import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/sc_colors.dart';
import '../../../../shared/widgets/sc_dialogs.dart';
import '../log_nav_handler.dart';
import 'people_list_view_model.dart';

/// `/log/new/people`: the people added for Q7, with add / edit / remove.
class PeopleListScreen extends StatelessWidget {
  const PeopleListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PeopleListViewModel>();
    // No open flow (submitted, or released): the router's redirect sends deep links to /log/new.
    if (vm.draft == null) return const Scaffold(body: SizedBox.shrink());
    final people = vm.people;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) handleLogNav(context, vm.previous());
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Back',
            onPressed: () => handleLogNav(context, vm.previous()),
          ),
          title: const Text('People you helped'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            vm.tooMany
                ? Text(
                    '${people.length} people added, but question 5 says you helped ${vm.peopleHelped}. '
                    'Remove someone below, or go back and change question 5.',
                    style: const TextStyle(color: ScColors.error),
                  )
                : Text('${people.length} of ${vm.peopleHelped} added',
                    style: const TextStyle(color: ScColors.textSecondary)),
            const SizedBox(height: 12),
            if (people.isEmpty) const ScEmptyState(message: 'No one added yet.', icon: Icons.person_outline),
            for (var i = 0; i < people.length; i++)
              Card(
                child: ListTile(
                  title: Text(people[i].displayName.isEmpty ? 'Person ${i + 1}' : people[i].displayName),
                  subtitle: Text(
                    people[i].helpProvided.map((t) => t.label).join(', '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => handleLogNav(context, vm.edit(i)),
                  trailing: IconButton(
                    tooltip: 'Remove',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final ok = await showScConfirm(
                        context,
                        title: 'Remove this person?',
                        message: 'Their details will be removed from this log.',
                        confirmLabel: 'Remove',
                        cancelLabel: 'Cancel',
                        destructive: true,
                      );
                      if (ok == true) await vm.remove(i);
                    },
                  ),
                ),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: vm.canAddMore ? () => handleLogNav(context, vm.add()) : null,
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Add Person'),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: FilledButton(
              onPressed: vm.tooMany ? null : () => handleLogNav(context, vm.next()),
              child: const Text('Next'),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/router/routes.dart';
import '../../core/theme/sc_colors.dart';
import '../../shared/widgets/sc_dialogs.dart';
import '../../shared/widgets/sc_log_card.dart';
import '../auth/domain/app_user.dart';
import '../session/ui/session_view_model.dart';
import 'profile_view_models.dart';

/// `/profile`. Signed out: a sign-in prompt. Signed in: impact and account actions.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _loadedFor;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionViewModel>();
    final vm = context.watch<ProfileViewModel>();
    final user = session.user;

    if (session.isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (user == null) {
      _loadedFor = null;
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.account_circle_outlined, size: 72, color: ScColors.textSecondary),
              const SizedBox(height: 16),
              const Text('Sign in to log interactions and see your impact.', textAlign: TextAlign.center),
              const SizedBox(height: 20),
              FilledButton(onPressed: () => context.go(Routes.login), child: const Text('Sign In')),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: () => context.go(Routes.signUp), child: const Text('Create account')),
            ]),
          ),
        ),
      );
    }
    if (_loadedFor != user.uid) {
      _loadedFor = user.uid;
      WidgetsBinding.instance.addPostFrameCallback((_) => vm.loadImpact());
    }

    final impact = vm.state.impact;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: ScColors.card,
              backgroundImage: user.photoUrl == null ? null : NetworkImage(user.photoUrl!),
              child: user.photoUrl == null ? const Icon(Icons.person, size: 32) : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(user.displayName.isEmpty ? 'StreetCare volunteer' : user.displayName,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                ScRoleBadge(role: user.role),
              ]),
            ),
          ]),
          const SizedBox(height: 20),
          const Text('Your Impact', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(children: [
            _ImpactTile(label: 'People helped', value: impact?.peopleHelped),
            _ImpactTile(label: 'Outreaches', value: impact?.totalOutreaches),
            _ImpactTile(label: 'Items donated', value: impact?.itemsDonated),
          ]),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => context.go(Routes.myLogs),
            icon: const Icon(Icons.list_alt),
            label: const Text('My Interaction Logs'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => context.go(Routes.logNew),
            icon: const Icon(Icons.add),
            label: const Text('Log an Interaction'),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit Profile'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go(Routes.editProfile),
              ),
              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: const Text('Change Password'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go(Routes.changePassword),
              ),
              ListTile(
                leading: const Icon(Icons.military_tech_outlined),
                title: const Text('My Badges'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go(Routes.badges),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: vm.state.isBusy ? null : vm.signOut,
            child: const Text('Sign Out'),
          ),
          TextButton(
            onPressed: vm.state.isBusy
                ? null
                : () async {
                    final ok = await showScConfirm(
                      context,
                      title: 'Delete account?',
                      message: 'This permanently deletes your account and profile. Logs you already '
                          'submitted stay anonymous in StreetCare records.',
                      confirmLabel: 'Delete',
                      cancelLabel: 'Cancel',
                      destructive: true,
                    );
                    if (ok != true) return;
                    final error = await vm.deleteAccount();
                    if (context.mounted && error != null) showScSnack(context, error);
                  },
            child: const Text('Delete Account', style: TextStyle(color: ScColors.error)),
          ),
        ],
      ),
    );
  }
}

class _ImpactTile extends StatelessWidget {
  const _ImpactTile({required this.label, required this.value});
  final String label;
  final int? value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Column(children: [
              Text(value?.toString() ?? '–',
                  style: const TextStyle(color: ScColors.yellow, fontSize: 22, fontWeight: FontWeight.w800)),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: ScColors.textSecondary, fontSize: 12)),
            ]),
          ),
        ),
      );
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final _name = TextEditingController(text: context.read<EditProfileViewModel>().currentName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EditProfileViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          controller: _name,
          decoration: InputDecoration(labelText: 'Name shown on your logs', errorText: vm.state.message),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: vm.state.isBusy
              ? null
              : () async {
                  if (await vm.save(_name.text) && context.mounted) context.go(Routes.profile);
                },
          child: const Text('Save'),
        ),
      ]),
    );
  }
}

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ChangePasswordViewModel>();
    Widget field(String label, TextEditingController c) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextField(controller: c, obscureText: true, decoration: InputDecoration(labelText: label)),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Change Password')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Only for accounts that sign in with email and password.',
            style: TextStyle(color: ScColors.textSecondary)),
        const SizedBox(height: 16),
        field('Current password', _current),
        field('New password', _next),
        field('Confirm new password', _confirm),
        if (vm.state.message != null)
          Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(vm.state.message!)),
        FilledButton(
          onPressed: vm.state.isBusy
              ? null
              : () async {
                  final ok = await vm.submit(current: _current.text, next: _next.text, confirm: _confirm.text);
                  if (ok && context.mounted) context.go(Routes.profile);
                },
          child: const Text('Change Password'),
        ),
      ]),
    );
  }
}

/// `/profile/badges`: the four roles; the user's own is highlighted.
class BadgesScreen extends StatelessWidget {
  const BadgesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final role = context.watch<SessionViewModel>().user?.role;
    return Scaffold(
      appBar: AppBar(title: const Text('My Badges')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (final r in UserRole.values)
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: r == role ? roleColor(r) : ScColors.border, width: r == role ? 2 : 1),
            ),
            child: ListTile(
              leading: Icon(Icons.verified, color: r == role ? roleColor(r) : ScColors.textSecondary),
              title: Text(r.label),
              subtitle: Text(r == role ? 'Your current role' : 'Assigned by StreetCare'),
            ),
          ),
      ]),
    );
  }
}

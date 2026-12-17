import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/router/routes.dart';
import '../../core/theme/sc_colors.dart';
import '../../shared/widgets/sc_dialogs.dart';
import '../../shared/widgets/sc_log_card.dart';
import '../auth/domain/app_user.dart';
import '../auth/domain/auth_repository.dart';
import '../session/ui/session_view_model.dart';
import 'profile_view_models.dart';

/// `/profile`. Signed out: a sign-in prompt. Signed in: impact and account actions.
/// Your Impact loads when the account changes; pull down to refresh it.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionViewModel>();
    final user = session.user;
    if (session.isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: user == null ? const _SignedOut() : _SignedIn(user),
    );
  }
}

class _SignedOut extends StatelessWidget {
  const _SignedOut();

  @override
  Widget build(BuildContext context) => Center(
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
      );
}

class _SignedIn extends StatelessWidget {
  const _SignedIn(this.user);
  final AppUser user;

  Future<void> _signOut(BuildContext context) async {
    final error = await context.read<ProfileViewModel>().signOut();
    if (error != null && context.mounted) showScSnack(context, error);
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final ok = await showScConfirm(
      context,
      title: 'Delete account?',
      message: 'This permanently deletes your account and profile. Logs you already '
          'submitted stay anonymous in StreetCare records.',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      destructive: true,
    );
    if (ok != true || !context.mounted) return;
    final error = await context.read<ProfileViewModel>().deleteAccount();
    if (error != null && context.mounted) showScSnack(context, error);
  }

  Widget _link(BuildContext context, IconData icon, String title, String route) => ListTile(
        leading: Icon(icon),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.go(route),
      );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();
    final s = vm.state;
    final impact = s.impact;
    final photoUrl = user.photoUrl;
    return RefreshIndicator(
      onRefresh: vm.loadImpact,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Row(children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: ScColors.card,
              backgroundImage: photoUrl == null ? null : NetworkImage(photoUrl),
              // A broken photo link falls back to the icon instead of throwing.
              onBackgroundImageError: photoUrl == null ? null : (_, __) {},
              child: photoUrl == null ? const Icon(Icons.person, size: 32) : null,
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
          if (s.impactFailed)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text("Couldn't load your impact. Pull down to retry.",
                  style: TextStyle(color: ScColors.error, fontSize: 12)),
            ),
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
              _link(context, Icons.edit_outlined, 'Edit Profile', Routes.editProfile),
              _link(context, Icons.lock_outline, 'Change Password', Routes.changePassword),
              _link(context, Icons.military_tech_outlined, 'My Badges', Routes.badges),
            ]),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: s.isBusy ? null : () => _signOut(context),
            child: const Text('Sign Out'),
          ),
          TextButton(
            onPressed: s.isBusy ? null : () => _deleteAccount(context),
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

  Future<void> _save() async {
    final saved = await context.read<EditProfileViewModel>().save(_name.text);
    if (saved && mounted) context.go(Routes.profile);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<EditProfileViewModel>().state;
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          controller: _name,
          maxLength: EditProfileViewModel.maxNameLength,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onSubmitted: s.isBusy ? null : (_) => _save(),
          decoration: InputDecoration(labelText: 'Name shown on your logs', errorText: s.error),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: s.isBusy ? null : _save, child: const Text('Save')),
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

  Future<void> _submit() async {
    final changed = await context
        .read<ChangePasswordViewModel>()
        .submit(current: _current.text, next: _next.text, confirm: _confirm.text);
    if (!changed || !mounted) return;
    showScSnack(context, 'Password changed.'); // the app-wide messenger keeps it visible on Profile
    context.go(Routes.profile);
  }

  Widget _field(String label, TextEditingController c, {bool last = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          obscureText: true,
          textInputAction: last ? TextInputAction.done : TextInputAction.next,
          onSubmitted: last ? (_) => _submit() : null,
          decoration: InputDecoration(labelText: label),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ChangePasswordViewModel>();
    final s = vm.state;
    return Scaffold(
      appBar: AppBar(title: const Text('Change Password')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: vm.canChangePassword
            ? [
                _field('Current password', _current),
                _field('New password (at least $minPasswordLength characters)', _next),
                _field('Confirm new password', _confirm, last: true),
                if (s.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(s.error!, style: const TextStyle(color: ScColors.error)),
                  ),
                FilledButton(onPressed: s.isBusy ? null : _submit, child: const Text('Change Password')),
              ]
            : const [
                Text(
                  'You sign in with Google, so there is no StreetCare password to change. '
                  'Manage your password in your Google account.',
                  style: TextStyle(color: ScColors.textSecondary),
                ),
              ],
      ),
    );
  }
}

/// `/profile/badges`: the four roles; the user's own is highlighted.
class BadgesScreen extends StatelessWidget {
  const BadgesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final myRole = context.select<SessionViewModel, UserRole?>((s) => s.user?.role);
    return Scaffold(
      appBar: AppBar(title: const Text('My Badges')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (final r in UserRole.values) _BadgeCard(role: r, isMine: r == myRole),
      ]),
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.role, required this.isMine});
  final UserRole role;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final color = isMine ? roleColor(role) : ScColors.textSecondary;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isMine ? color : ScColors.border, width: isMine ? 2 : 1),
      ),
      child: ListTile(
        leading: Icon(Icons.verified, color: color),
        title: Text(role.label),
        subtitle: Text(isMine ? 'Your current role' : 'Assigned by StreetCare'),
      ),
    );
  }
}

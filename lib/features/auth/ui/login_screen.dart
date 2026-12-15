import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/router/routes.dart';
import '../../../core/theme/sc_colors.dart';
import 'login_view_model.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.from, this.startInSignUp = false});
  final String? from;
  final bool startInSignUp;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _organization = TextEditingController();
  late bool _signUp = widget.startInSignUp;

  void _toggleMode() {
    setState(() => _signUp = !_signUp);
    context.read<LoginViewModel>().clearMessages();
  }

  @override
  void dispose() {
    _name.dispose();
    _organization.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _done(bool ok) {
    if (ok && mounted) context.go(widget.from ?? Routes.profile);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LoginViewModel>();
    final s = vm.state;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.close), onPressed: () => context.go(Routes.profile)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(_signUp ? 'Create your account' : 'Welcome to StreetCare',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(_signUp ? 'Join StreetCare to log interactions and see your impact.' : 'Sign in to log interactions and see your impact.',
                style: TextStyle(color: ScColors.textSecondary)),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: s.isLoading ? null : () async => _done(await vm.signInWithGoogle()),
              icon: const Icon(Icons.g_mobiledata, size: 28),
              label: const Text('Continue with Google'),
            ),
            const SizedBox(height: 24),
            const Row(children: [
              Expanded(child: Divider()),
              Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('or')),
              Expanded(child: Divider()),
            ]),
            const SizedBox(height: 24),
            if (_signUp) ...[
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Password',
                helperText: _signUp ? 'At least 6 characters' : null,
              ),
            ),
            if (_signUp) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _organization,
                decoration: const InputDecoration(labelText: 'Organization (optional)'),
              ),
            ],
            if (s.error != null) ...[
              const SizedBox(height: 12),
              Text(s.error!, style: const TextStyle(color: ScColors.error)),
            ],
            if (s.info != null) ...[
              const SizedBox(height: 12),
              Text(s.info!, style: const TextStyle(color: ScColors.chapterLeader)),
            ],
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: s.isLoading
                  ? null
                  : () async => _done(_signUp
                      ? await vm.signUpWithEmail(
                          name: _name.text,
                          email: _email.text,
                          password: _password.text,
                          organization: _organization.text,
                        )
                      : await vm.signInWithEmail(_email.text, _password.text)),
              child: s.isLoading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(_signUp ? 'Create account' : 'Sign in with email'),
            ),
            if (!_signUp)
              TextButton(
                onPressed: () => vm.sendPasswordReset(_email.text),
                child: const Text('Forgot password?'),
              ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_signUp ? 'Already have an account?' : "Don't have an account?",
                    style: const TextStyle(color: ScColors.textSecondary)),
                TextButton(
                  onPressed: s.isLoading ? null : _toggleMode,
                  child: Text(_signUp ? 'Sign in' : 'Create one'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

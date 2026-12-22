import 'package:flutter/material.dart';

import '../services/api.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';

/// Sign in or create an account. Pops with true when the person is signed in.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _create = false;
  bool _busy = false;
  String? _error;
  bool _hide = true;
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final username = _user.text.trim();
    final password = _pass.text;
    if (username.isEmpty || password.isEmpty) {
      setState(() => _error = 'Enter your username and password.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_create) {
        await Session.I.register(username, password, _name.text.trim(), _email.text.trim());
      } else {
        await Session.I.signIn(username, password);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientPage(
      title: _create ? 'Create account' : 'Sign in',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _create
                ? 'An account lets you save favorites, comment and send feedback. It is free and optional.'
                : 'Sign in to use your favorites, comments and feedback.',
            style: TextStyle(color: context.kc.muted),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _user,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.next,
            decoration: fieldDecoration(context, 'Username',
                helper: _create ? '3-30 letters, numbers, dot, dash or underscore' : null),
          ),
          const SizedBox(height: 12),
          if (_create) ...[
            TextField(
              controller: _name,
              textInputAction: TextInputAction.next,
              decoration: fieldDecoration(context, 'Name shown on comments (optional)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: fieldDecoration(context, 'Email (optional)',
                  helper: 'Only used so the owner can reach you'),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _pass,
            obscureText: _hide,
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: (_) => _busy ? null : _submit(),
            decoration: fieldDecoration(context, 'Password',
                    helper: _create ? 'At least 8 characters' : null)
                .copyWith(
              suffixIcon: IconButton(
                icon: Icon(_hide ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _hide = !_hide),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.red)),
          ],
          const SizedBox(height: 18),
          GradientButton(
            label: _busy ? 'Please wait...' : (_create ? 'Create account' : 'Sign in'),
            onPressed: _busy ? null : _submit,
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _create = !_create;
                        _error = null;
                      }),
              child: Text(_create
                  ? 'I already have an account'
                  : 'Create a free account'),
            ),
          ),
        ],
      ),
    );
  }
}

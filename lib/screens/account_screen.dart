import 'package:flutter/material.dart';
import 'package:kstore_native/kstore_native.dart';

import '../services/api.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'auth_screen.dart';
import 'feedback_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    KStoreNative.appVersion().then((v) {
      if (mounted) setState(() => _version = v.name.isEmpty ? '' : '${v.name} (build ${v.build})');
    });
  }

  Future<void> _appearance() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => ValueListenableBuilder<ThemeMode>(
        valueListenable: ThemeController.mode,
        builder: (ctx, mode, _) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: SectionTitle('Appearance'),
              ),
              for (final m in ThemeMode.values)
                ListTile(
                  leading: Icon(mode == m ? Icons.radio_button_checked : Icons.radio_button_off),
                  title: Text(m == ThemeMode.system
                      ? 'Follow my phone'
                      : m == ThemeMode.light
                          ? 'Light'
                          : 'Dark'),
                  onTap: () => ThemeController.set(m),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _changePassword() async {
    final old = TextEditingController();
    final fresh = TextEditingController();
    String? error;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Change password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: old,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Current password'),
              ),
              TextField(
                controller: fresh,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New password (8+ characters)'),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error!, style: const TextStyle(color: Colors.red)),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                try {
                  await Api.post('change_password', {
                    'old_password': old.text,
                    'new_password': fresh.text,
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (mounted) showMessage(context, 'Password changed.');
                } on ApiException catch (e) {
                  setLocal(() => error = e.message);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    old.dispose();
    fresh.dispose();
  }

  Future<void> _deleteAccount() async {
    final pw = TextEditingController();
    String? error;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Delete account?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Your account, favorites, comments and messages will be removed. This cannot be undone.'),
              TextField(
                controller: pw,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Enter your password'),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error!, style: const TextStyle(color: Colors.red)),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.red),
              onPressed: () async {
                try {
                  await Api.post('delete_account', {'password': pw.text});
                  await Session.I.afterAccountDeleted();
                  if (ctx.mounted) Navigator.of(ctx).pop();
                } on ApiException catch (e) {
                  setLocal(() => error = e.message);
                }
              },
              child: const Text('Delete'),
            ),
          ],
        ),
      ),
    );
    pw.dispose();
  }

  Widget _tile(IconData icon, String title, VoidCallback onTap, {Color? color}) {
    return ListTile(
      leading: Icon(icon, color: color ?? context.kc.muted),
      title: Text(title, style: TextStyle(color: color ?? context.kc.ink)),
      trailing: Icon(Icons.chevron_right, color: context.kc.muted),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Session.I,
      builder: (context, _) {
        final user = Session.I.user;
        return GradientPage(
          title: 'Account',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (user == null)
                SheetCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionTitle('You are browsing without an account'),
                      Text(
                        'That is fine. An account is optional and lets you save favorites, comment and send feedback.',
                        style: TextStyle(color: context.kc.muted),
                      ),
                      const SizedBox(height: 14),
                      GradientButton(
                        label: 'Sign in or create account',
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<bool>(builder: (_) => const AuthScreen()),
                        ),
                      ),
                    ],
                  ),
                )
              else
                SheetCard(
                  child: Row(
                    children: [
                      AppIcon(url: '', name: user.displayName.isEmpty ? user.username : user.displayName, size: 56),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.displayName.isEmpty ? user.username : user.displayName,
                              style: TextStyle(color: context.kc.ink, fontSize: 18, fontWeight: FontWeight.w800),
                            ),
                            Text('@${user.username}', style: TextStyle(color: context.kc.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              SheetCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    if (user != null)
                      _tile(Icons.feedback_outlined, 'Send feedback', () => Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => const FeedbackScreen()),
                          )),
                    if (user == null)
                      _tile(Icons.feedback_outlined, 'Send feedback', () async {
                        if (await requireAccount(context, 'Sign in to send feedback.') && context.mounted) {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => const FeedbackScreen()),
                          );
                        }
                      }),
                    _tile(Icons.palette_outlined, 'Appearance', _appearance),
                    if (user != null) _tile(Icons.lock_outline, 'Change password', _changePassword),
                    if (user != null)
                      _tile(Icons.logout, 'Sign out', () async {
                        if (await confirm(context, 'Sign out?', 'You can sign in again any time.', yes: 'Sign out')) {
                          await Session.I.signOut();
                        }
                      }),
                    if (user != null)
                      _tile(Icons.delete_forever_outlined, 'Delete my account', _deleteAccount, color: AppColors.red),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  _version.isEmpty ? 'K-Store' : 'K-Store $_version',
                  style: TextStyle(color: context.kc.muted, fontSize: 12),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

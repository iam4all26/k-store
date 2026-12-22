import 'package:flutter/material.dart';
import 'package:kstore_native/kstore_native.dart';

import '../services/api.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../widgets/common.dart';
import '../widgets/tiles.dart';
import '../widgets/ui.dart';
import 'admin_home_screen.dart';
import 'auth_screen.dart';
import 'favorites_screen.dart';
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

  void _about() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('About K-Store'),
        content: Text(
            'All Kainuwa apps and software in one place.\n\n${_version.isEmpty ? '' : 'Version $_version'}'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _tile(IconData icon, String title, VoidCallback onTap,
      {Color? color, String sub = ''}) {
    return MenuTile(icon: icon, title: title, subtitle: sub, onTap: onTap, color: color);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Session.I,
      builder: (context, _) {
        final user = Session.I.user;
        final shownName =
            user == null ? '' : (user.displayName.isEmpty ? user.username : user.displayName);
        return GradientPage(
          title: 'Profile',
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
                        icon: Icons.person,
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
                      AppIcon(url: '', name: shownName, size: 62),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(shownName,
                                style: TextStyle(
                                    color: context.kc.ink,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800)),
                            Text('@${user.username}',
                                style: TextStyle(color: context.kc.muted)),
                            if (Session.I.isStaff)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: TagChip(user.role),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 14),
              if (Session.I.isStaff)
                _tile(Icons.dashboard_customize_rounded, 'Manage store', () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const AdminHomeScreen()),
                  );
                }, sub: 'Apps, comments, feedback and users'),
              _tile(Icons.favorite_rounded, 'Favorites', () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const FavoritesScreen()),
                );
              }, color: const Color(0xFFEC4899), sub: 'Apps you saved'),
              _tile(Icons.feedback_outlined, 'Send feedback', () async {
                if (user != null ||
                    await requireAccount(context, 'Sign in to send feedback.')) {
                  if (!context.mounted) return;
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const FeedbackScreen()),
                  );
                }
              }, sub: 'Tell us what to improve'),
              _tile(Icons.palette_outlined, 'Appearance', _appearance,
                  sub: 'Light, dark or follow your phone'),
              if (user != null)
                _tile(Icons.lock_outline, 'Change password', _changePassword,
                    sub: 'Keep your account safe'),
              _tile(Icons.info_outline, 'About K-Store', _about,
                  sub: _version.isEmpty ? 'Version' : 'Version $_version'),
              if (user != null)
                _tile(Icons.logout, 'Sign out', () async {
                  if (await confirm(context, 'Sign out?', 'You can sign in again any time.',
                      yes: 'Sign out')) {
                    await Session.I.signOut();
                  }
                }, color: AppColors.red),
              if (user != null)
                _tile(Icons.delete_forever_outlined, 'Delete my account', _deleteAccount,
                    color: AppColors.red, sub: 'Removes your account and data'),
              const SizedBox(height: 10),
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

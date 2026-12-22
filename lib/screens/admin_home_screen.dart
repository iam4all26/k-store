import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'admin_apps_screen.dart';
import 'admin_comments_screen.dart';
import 'admin_feedback_screen.dart';
import 'admin_users_screen.dart';

/// Shown only to admin and moderator accounts (see ShellScreen).
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  Map<String, dynamic>? _stats;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    Session.I.addListener(_load);
  }

  @override
  void dispose() {
    Session.I.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!Session.I.isStaff) return;
    try {
      final r = await Api.get('admin_overview');
      if (!mounted) return;
      setState(() {
        _stats = r;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    }
  }

  Widget _stat(String label, String value) {
    return Container(
      width: 104,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: context.kc.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.kc.border),
      ),
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                  color: context.kc.ink, fontSize: 22, fontWeight: FontWeight.w800)),
          Text(label, style: TextStyle(color: context.kc.muted, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _tile(IconData icon, String title, String sub, Widget page) {
    return ListTile(
      leading: Icon(icon, color: AppColors.purple),
      title: Text(title, style: TextStyle(color: context.kc.ink)),
      subtitle: Text(sub, style: TextStyle(color: context.kc.muted)),
      trailing: Icon(Icons.chevron_right, color: context.kc.muted),
      onTap: () async {
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
        _load();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _stats;
    final admin = Session.I.isAdmin;
    return GradientPage(
      title: 'Manage',
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh, color: Colors.white),
          onPressed: _load,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_error != null)
            ErrorBox(_error!, onRetry: _load)
          else if (s != null)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _stat('Apps', '${asInt(s['apps'])}'),
                _stat('Users', '${asInt(s['users'])}'),
                _stat('Downloads', '${asInt(s['downloads'])}'),
                _stat('Comments', '${asInt(s['comments'])}'),
                _stat('Open feedback', '${asInt(s['open_feedback'])}'),
              ],
            ),
          const SizedBox(height: 14),
          SheetCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _tile(Icons.inbox_outlined, 'Feedback inbox', 'Messages from users',
                    const AdminFeedbackScreen()),
                _tile(Icons.forum_outlined, 'Comments', 'Review and remove comments',
                    const AdminCommentsScreen()),
                if (admin)
                  _tile(Icons.apps_outlined, 'Apps', 'Add, edit, hide or delete apps',
                      const AdminAppsScreen()),
                if (admin)
                  _tile(Icons.people_outline, 'Users', 'Roles and bans',
                      const AdminUsersScreen()),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const PreviewNote(
              'APK, icon and screenshot files are uploaded in the website admin panel for now.'),
        ],
      ),
    );
  }
}

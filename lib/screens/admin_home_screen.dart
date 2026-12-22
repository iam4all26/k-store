import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/tiles.dart';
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

  Widget _stat(String label, String value, IconData icon, Color color, double width) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
      decoration: BoxDecoration(
        color: context.kc.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.kc.border, width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withAlpha(36),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: TextStyle(
                        color: context.kc.ink,
                        fontSize: 22,
                        fontWeight: FontWeight.w800)),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: context.kc.muted, fontSize: 12.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(IconData icon, String title, String sub, Widget page, Color color) {
    return MenuTile(
      icon: icon,
      title: title,
      subtitle: sub,
      color: color,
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
            LayoutBuilder(builder: (context, box) {
              final w = (box.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _stat('Apps', '${asInt(s['apps'])}', Icons.apps_rounded, AppColors.purple, w),
                  _stat('Users', '${asInt(s['users'])}', Icons.people_alt_rounded, const Color(0xFF2563EB), w),
                  _stat('Downloads', '${asInt(s['downloads'])}', Icons.download_rounded, AppColors.green, w),
                  _stat('Comments', '${asInt(s['comments'])}', Icons.forum_rounded, const Color(0xFFEA580C), w),
                  _stat('Open feedback', '${asInt(s['open_feedback'])}', Icons.inbox_rounded, AppColors.red, box.maxWidth),
                ],
              );
            }),
          const SizedBox(height: 16),
          _tile(Icons.inbox_rounded, 'Feedback inbox', 'Messages from users',
              const AdminFeedbackScreen(), AppColors.red),
          _tile(Icons.forum_rounded, 'Comments', 'Review and remove comments',
              const AdminCommentsScreen(), const Color(0xFFEA580C)),
          if (admin)
            _tile(Icons.apps_rounded, 'Apps', 'Add, edit, hide or delete apps',
                const AdminAppsScreen(), AppColors.purple),
          if (admin)
            _tile(Icons.people_alt_rounded, 'Users', 'Roles and bans',
                const AdminUsersScreen(), const Color(0xFF2563EB)),
        ],
      ),
    );
  }
}

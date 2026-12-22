import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  List<AdminUser> _users = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await Api.get('admin_users');
      final list = asMapList(r['users']).map(AdminUser.fromJson).toList();
      if (!mounted) return;
      setState(() {
        _users = list;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _setRole(AdminUser u, String role) async {
    if (role == 'admin' &&
        !await confirm(context, 'Make ${u.username} an admin?',
            'Admins can edit and delete apps and change other people\'s roles.',
            yes: 'Make admin')) {
      return;
    }
    try {
      await Api.post('admin_user_role', {'id': u.id, 'role': role});
      _load();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  Future<void> _ban(AdminUser u, bool ban) async {
    if (ban &&
        !await confirm(context, 'Ban ${u.username}?',
            'They are signed out and cannot sign in again until you unban them.',
            yes: 'Ban', danger: true)) {
      return;
    }
    try {
      await Api.post('admin_user_ban', {'id': u.id, 'banned': ban});
      _load();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = Session.I.user?.id ?? 0;
    return GradientPage(
      title: 'Users',
      child: _loading
          ? const LoadingBox()
          : _error != null
              ? ErrorBox(_error!, onRetry: _load)
              : Column(
                  children: [
                    for (final u in _users)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SheetCard(
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        u.displayName.isEmpty ? u.username : u.displayName,
                                        style: TextStyle(
                                            color: context.kc.ink,
                                            fontWeight: FontWeight.w700)),
                                    Text('@${u.username}${u.email.isEmpty ? '' : ' · ${u.email}'}',
                                        style: TextStyle(
                                            color: context.kc.muted, fontSize: 12)),
                                    const SizedBox(height: 4),
                                    Wrap(spacing: 6, children: [
                                      TagChip(u.role,
                                          color: u.role == 'user' ? null : AppColors.purple),
                                      if (u.banned)
                                        const TagChip('banned', color: AppColors.red),
                                    ]),
                                  ],
                                ),
                              ),
                              if (u.id != me)
                                PopupMenuButton<String>(
                                  onSelected: (v) {
                                    if (v == 'ban') {
                                      _ban(u, true);
                                    } else if (v == 'unban') {
                                      _ban(u, false);
                                    } else {
                                      _setRole(u, v);
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    if (u.role != 'user')
                                      const PopupMenuItem(value: 'user', child: Text('Make normal user')),
                                    if (u.role != 'moderator')
                                      const PopupMenuItem(value: 'moderator', child: Text('Make moderator')),
                                    if (u.role != 'admin')
                                      const PopupMenuItem(value: 'admin', child: Text('Make admin')),
                                    PopupMenuItem(
                                      value: u.banned ? 'unban' : 'ban',
                                      child: Text(u.banned ? 'Unban' : 'Ban'),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
    );
  }
}

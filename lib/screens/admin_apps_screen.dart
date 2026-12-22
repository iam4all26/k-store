import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'admin_app_edit_screen.dart';

class AdminAppsScreen extends StatefulWidget {
  const AdminAppsScreen({super.key});

  @override
  State<AdminAppsScreen> createState() => _AdminAppsScreenState();
}

class _AdminAppsScreenState extends State<AdminAppsScreen> {
  List<AppSummary> _apps = [];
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
      final r = await Api.get('admin_apps');
      final list = asMapList(r['apps']).map(AppSummary.fromJson).toList();
      if (!mounted) return;
      setState(() {
        _apps = list;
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

  Future<void> _edit(int id) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => AdminAppEditScreen(appId: id)),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return GradientPage(
      title: 'Apps',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GradientButton(label: 'Add an app', icon: Icons.add, onPressed: () => _edit(0)),
          const SizedBox(height: 14),
          if (_loading)
            const LoadingBox()
          else if (_error != null)
            ErrorBox(_error!, onRetry: _load)
          else
            for (final a in _apps)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FocusTap(
                  radius: 18,
                  onTap: () => _edit(a.id),
                  child: SheetCard(
                    child: Row(
                      children: [
                        AppIcon(url: a.icon, name: a.name, size: 48),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(a.name,
                                  style: TextStyle(
                                      color: context.kc.ink,
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 4),
                              Wrap(spacing: 6, children: [
                                TagChip(a.published ? 'Published' : 'Hidden',
                                    color: a.published ? AppColors.green : AppColors.red),
                                if (a.featured) const TagChip('Featured'),
                                TagChip('${a.downloads} downloads'),
                              ]),
                            ],
                          ),
                        ),
                        Icon(Icons.edit_outlined, color: context.kc.muted),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

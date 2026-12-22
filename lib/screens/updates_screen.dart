import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/store_updates.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'app_detail_screen.dart';

/// Store apps installed on this phone, with the ones that have a newer version first.
class UpdatesScreen extends StatefulWidget {
  const UpdatesScreen({super.key});

  @override
  State<UpdatesScreen> createState() => _UpdatesScreenState();
}

class _UpdatesScreenState extends State<UpdatesScreen> {
  @override
  void initState() {
    super.initState();
    if (StoreUpdates.I.apps.isEmpty && !StoreUpdates.I.loading) StoreUpdates.I.refresh();
  }

  void _open(AppSummary a) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => AppDetailScreen(slug: a.slug, title: a.name)),
    );
  }

  Widget _row(AppSummary a, bool update) {
    final have = StoreUpdates.I.installedCode(a.package);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () => _open(a),
        child: SheetCard(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(
            children: [
              AppIcon(url: a.icon, name: a.name, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: context.kc.ink,
                            fontWeight: FontWeight.w800,
                            fontSize: 16)),
                    Text(
                      update
                          ? 'New version ${a.version.isEmpty ? '' : a.version} (build ${a.versionCode}), you have build $have'
                          : 'Up to date  ·  build $have',
                      style: TextStyle(color: context.kc.muted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (update)
                SizedBox(
                  height: 36,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                    onPressed: () => _open(a),
                    child: const Text('Update'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoreUpdates.I,
      builder: (context, _) {
        final u = StoreUpdates.I;
        final updates = u.updates;
        final current = u.upToDate;
        return GradientPage(
          title: 'Updates',
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              onPressed: u.loading ? null : u.refresh,
            ),
          ],
          child: u.loading && u.apps.isEmpty
              ? const LoadingBox()
              : u.error != null && u.apps.isEmpty
                  ? ErrorBox(u.error!, onRetry: u.refresh)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionTitle(updates.isEmpty
                            ? 'Everything is up to date'
                            : '${updates.length} update${updates.length == 1 ? '' : 's'} available'),
                        for (final a in updates) _row(a, true),
                        if (current.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          const SectionTitle('Installed and up to date'),
                          for (final a in current) _row(a, false),
                        ],
                        if (updates.isEmpty && current.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Text(
                              'None of the store apps are installed on this phone yet.',
                              style: TextStyle(color: context.kc.muted),
                            ),
                          ),
                      ],
                    ),
        );
      },
    );
  }
}

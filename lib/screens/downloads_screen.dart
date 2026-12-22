import 'dart:io';

import 'package:flutter/material.dart';

import '../services/apk_actions.dart';
import '../services/download_manager.dart';
import '../services/store_updates.dart';
import '../theme/app_theme.dart';
import '../widgets/apk_button.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'app_detail_screen.dart';

/// Everything downloaded inside K-Store, with pause, resume and install.
class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: DownloadManager.I,
      builder: (context, _) {
        final tasks = DownloadManager.I.tasks;
        return GradientPage(
          title: 'Downloads',
          child: tasks.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 50),
                  child: Column(
                    children: [
                      Icon(Icons.download_rounded, size: 56, color: context.kc.muted),
                      const SizedBox(height: 12),
                      Text(
                        'Nothing downloaded yet.\nOpen an app and tap Download & Install.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: context.kc.muted),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [for (final t in tasks) _DownloadRow(task: t)],
                ),
        );
      },
    );
  }
}

class _DownloadRow extends StatelessWidget {
  const _DownloadRow({required this.task});

  final DlTask task;

  String _status() {
    switch (task.state) {
      case DlState.downloading:
        return 'Downloading ${(task.progress * 100).round()}%  ·  ${fmtMb(task.received)}'
            '${task.total > 0 ? ' / ${fmtMb(task.total)}' : ''}';
      case DlState.paused:
        return 'Paused ${(task.progress * 100).round()}%  ·  ${fmtMb(task.received)}';
      case DlState.failed:
        return 'Failed';
      case DlState.done:
        return 'Downloaded  ·  ${fmtMb(task.total)}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = task;
    final m = DownloadManager.I;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
              builder: (_) => AppDetailScreen(slug: t.slug, title: t.name)),
        ),
        child: SheetCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppIcon(url: t.icon, name: t.name, size: 50),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.version.isEmpty ? t.name : '${t.name}  ${t.version}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: context.kc.ink,
                              fontWeight: FontWeight.w800,
                              fontSize: 16),
                        ),
                        Text(_status(),
                            style: TextStyle(color: context.kc.muted, fontSize: 12.5)),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert, color: context.kc.muted),
                    onSelected: (v) async {
                      if (v == 'delete') {
                        if (await confirm(context, 'Delete this download?',
                            'The downloaded file is removed from your phone.',
                            yes: 'Delete', danger: true)) {
                          m.remove(t.id);
                        }
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ],
              ),
              if (t.state != DlState.done) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: t.total > 0 ? t.progress : null,
                    minHeight: 7,
                  ),
                ),
              ],
              if (t.error.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(t.error,
                      style: const TextStyle(color: AppColors.red, fontSize: 13)),
                ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (t.state == DlState.downloading)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.pause),
                      label: const Text('Pause'),
                      onPressed: () => m.pause(t.id),
                    )
                  else if (t.state == DlState.paused || t.state == DlState.failed)
                    FilledButton.icon(
                      icon: const Icon(Icons.play_arrow),
                      label: Text(t.state == DlState.failed ? 'Try again' : 'Resume'),
                      onPressed: () => m.resume(t.id),
                    )
                  else
                    _InstallButton(task: t),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InstallButton extends StatefulWidget {
  const _InstallButton({required this.task});
  final DlTask task;

  @override
  State<_InstallButton> createState() => _InstallButtonState();
}

class _InstallButtonState extends State<_InstallButton> {
  bool? _exists;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final ok = await File(await DownloadManager.I.filePath(widget.task)).exists();
    if (mounted) setState(() => _exists = ok);
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.task;
    if (_exists == false) {
      return Text('The file is gone. Open the app page to download it again.',
          style: TextStyle(color: context.kc.muted, fontSize: 13));
    }
    final installedCode = StoreUpdates.I.installedCode(t.package);
    final isInstalled = t.package.isNotEmpty && StoreUpdates.I.installed.containsKey(t.package);
    final same = isInstalled && t.versionCode > 0 && installedCode >= t.versionCode;
    return FilledButton.icon(
      icon: Icon(same ? Icons.check : Icons.install_mobile),
      label: Text(same ? 'Installed' : 'Install'),
      onPressed: _exists == true ? () => installDownloaded(context, t) : null,
    );
  }
}

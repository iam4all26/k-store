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

/// Everything downloaded inside K-Store: tabs All / Downloading / Completed,
/// a round button on each row to pause, resume or install.
class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  int _tab = 0; // 0 all, 1 downloading, 2 completed
  bool _searching = false;
  String _query = '';

  Widget _chip(String label, int i) {
    final sel = _tab == i;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _tab = i),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: sel
                ? const LinearGradient(colors: [AppColors.purpleDark, AppColors.purple])
                : null,
            color: sel ? null : context.kc.card,
            border: Border.all(color: sel ? Colors.transparent : context.kc.border),
          ),
          child: Text(label,
              style: TextStyle(
                  color: sel ? Colors.white : context.kc.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([DownloadManager.I, StoreUpdates.I]),
      builder: (context, _) {
        final all = DownloadManager.I.tasks;
        final tasks = all.where((t) {
          if (_query.isNotEmpty &&
              !t.name.toLowerCase().contains(_query.toLowerCase())) {
            return false;
          }
          if (_tab == 1) return t.state != DlState.done;
          if (_tab == 2) return t.state == DlState.done;
          return true;
        }).toList();
        return GradientPage(
          title: 'Downloads',
          actions: [
            IconButton(
              icon: Icon(_searching ? Icons.close : Icons.search, color: Colors.white),
              onPressed: () => setState(() {
                _searching = !_searching;
                if (!_searching) _query = '';
              }),
            ),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_searching)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    autofocus: true,
                    decoration: fieldDecoration(context, 'Search downloads'),
                    onChanged: (v) => setState(() => _query = v.trim()),
                  ),
                ),
              Row(children: [_chip('All', 0), _chip('Downloading', 1), _chip('Completed', 2)]),
              const SizedBox(height: 14),
              if (tasks.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 50),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.download_rounded, size: 56, color: context.kc.muted),
                        const SizedBox(height: 12),
                        Text(
                          all.isEmpty
                              ? 'Nothing downloaded yet.\nOpen an app and tap Install.'
                              : 'Nothing in this list.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: context.kc.muted),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                for (final t in tasks) _DownloadRow(task: t),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Center(
                    child: Text('Press and hold a download to delete it.',
                        style: TextStyle(color: context.kc.muted, fontSize: 12)),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _DownloadRow extends StatefulWidget {
  const _DownloadRow({required this.task});

  final DlTask task;

  @override
  State<_DownloadRow> createState() => _DownloadRowState();
}

class _DownloadRowState extends State<_DownloadRow> {
  bool? _exists;

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void didUpdateWidget(covariant _DownloadRow old) {
    super.didUpdateWidget(old);
    if (widget.task.state == DlState.done && _exists == null) _check();
  }

  Future<void> _check() async {
    if (widget.task.state != DlState.done) return;
    final ok = await File(await DownloadManager.I.filePath(widget.task)).exists();
    if (mounted) setState(() => _exists = ok);
  }

  bool get _installed {
    final t = widget.task;
    final code = StoreUpdates.I.installedCode(t.package);
    return t.package.isNotEmpty &&
        StoreUpdates.I.installed.containsKey(t.package) &&
        t.versionCode > 0 &&
        code >= t.versionCode;
  }

  Widget _round(IconData icon, VoidCallback? onTap, {Color? color}) {
    final c = color ?? AppColors.purple;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: c.withAlpha(36),
        ),
        child: Icon(icon, color: c, size: 22),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.task;
    final m = DownloadManager.I;
    final done = t.state == DlState.done;

    String second;
    switch (t.state) {
      case DlState.downloading:
        second = '${fmtMb(t.received)}${t.total > 0 ? ' / ${fmtMb(t.total)}' : ''}';
        break;
      case DlState.paused:
        second = 'Paused  ·  ${fmtMb(t.received)}${t.total > 0 ? ' / ${fmtMb(t.total)}' : ''}';
        break;
      case DlState.failed:
        second = 'Failed';
        break;
      case DlState.done:
        second = _exists == false
            ? 'File removed. Open the app page to download again.'
            : _installed
                ? 'Installed'
                : 'Downloaded  ·  ${fmtMb(t.total)}  ·  tap the button to install';
        break;
    }

    Widget action;
    if (t.state == DlState.downloading) {
      action = _round(Icons.pause_rounded, () => m.pause(t.id));
    } else if (t.state == DlState.paused || t.state == DlState.failed) {
      action = _round(Icons.play_arrow_rounded, () => m.resume(t.id));
    } else if (_installed) {
      action = _round(Icons.check_rounded, null, color: AppColors.green);
    } else {
      action = _round(Icons.install_mobile_rounded,
          _exists == false ? null : () => installDownloaded(context, t));
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
              builder: (_) => AppDetailScreen(slug: t.slug, title: t.name)),
        ),
        onLongPress: () async {
          if (await confirm(context, 'Delete this download?',
              'The downloaded file is removed from your phone.',
              yes: 'Delete', danger: true)) {
            m.remove(t.id);
          }
        },
        child: SheetCard(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(
            children: [
              AppIcon(url: t.icon, name: t.name, size: 50),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            t.version.isEmpty ? t.name : '${t.name}  ${t.version}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: context.kc.ink,
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5),
                          ),
                        ),
                        if (!done && t.total > 0)
                          Text('${(t.progress * 100).round()}%',
                              style: TextStyle(
                                  color: context.kc.ink,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5)),
                      ],
                    ),
                    if (!done) ...[
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: LinearProgressIndicator(
                          value: t.total > 0 ? t.progress : null,
                          minHeight: 6,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(second,
                        style: TextStyle(color: context.kc.muted, fontSize: 12)),
                    if (t.error.isNotEmpty)
                      Text(t.error,
                          style: const TextStyle(color: AppColors.red, fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              action,
            ],
          ),
        ),
      ),
    );
  }
}

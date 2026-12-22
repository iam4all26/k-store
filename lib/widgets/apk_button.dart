import 'dart:io';

import 'package:flutter/material.dart';
import 'package:kstore_native/kstore_native.dart';

import '../models/models.dart';
import '../services/apk_actions.dart';
import '../services/download_manager.dart';
import '../services/store_updates.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';

/// The main button of an Android app: Download & Install, Update, Open,
/// with progress, pause and resume right inside the app.
class ApkButton extends StatefulWidget {
  const ApkButton({super.key, required this.app, required this.link});

  final AppDetail app;
  final AppLink link;

  @override
  State<ApkButton> createState() => _ApkButtonState();
}

class _ApkButtonState extends State<ApkButton> {
  bool _wasDownloading = false;
  bool _fileThere = false;

  String get _id => DownloadManager.taskId(widget.app.summary.id, widget.link.kind);

  @override
  void initState() {
    super.initState();
    DownloadManager.I.addListener(_onChange);
    StoreUpdates.I.addListener(_rebuild);
    StoreUpdates.I.lookup([widget.app.summary.package]);
    _checkFile();
  }

  @override
  void dispose() {
    DownloadManager.I.removeListener(_onChange);
    StoreUpdates.I.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  Future<void> _checkFile() async {
    final t = DownloadManager.I.byId(_id);
    var there = false;
    if (t != null && t.state == DlState.done) {
      there = await File(await DownloadManager.I.filePath(t)).exists();
    }
    if (mounted && there != _fileThere) setState(() => _fileThere = there);
  }

  void _onChange() {
    final t = DownloadManager.I.byId(_id);
    final nowDownloading = t?.state == DlState.downloading;
    if (_wasDownloading && t != null && t.state == DlState.done) {
      // Finished while this page is open: go straight to the installer.
      _fileThere = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) installDownloaded(context, t);
      });
    }
    _wasDownloading = nowDownloading;
    if (t?.state == DlState.done && !_fileThere) _checkFile();
    if (mounted) setState(() {});
  }

  Future<void> _start() async {
    final s = widget.app.summary;
    if (s.package.isNotEmpty) StoreUpdates.I.lookup([s.package]);
    await DownloadManager.I.start(widget.app, widget.link);
    final t = DownloadManager.I.byId(_id);
    _wasDownloading = t?.state == DlState.downloading;
    _checkFile();
  }

  Widget _primary(String label, IconData icon, VoidCallback onTap) =>
      GradientButton(label: label, icon: icon, onPressed: onTap);

  @override
  Widget build(BuildContext context) {
    final s = widget.app.summary;
    final t = DownloadManager.I.byId(_id);
    final have = StoreUpdates.I.installedCode(s.package);
    final installed = s.package.isNotEmpty && StoreUpdates.I.installed.containsKey(s.package);
    final outdated = installed && s.versionCode > have;
    final size = widget.app.size.isEmpty ? '' : '  (${widget.app.size})';

    if (t != null && (t.state == DlState.downloading || t.state == DlState.paused || t.state == DlState.failed)) {
      final active = t.state == DlState.downloading;
      final pct = t.total > 0 ? '${(t.progress * 100).round()}%' : '';
      return SheetCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    active
                        ? 'Downloading $pct'
                        : t.state == DlState.failed
                            ? 'Download failed'
                            : 'Paused $pct',
                    style: TextStyle(
                        color: context.kc.ink, fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
                Text('${fmtMb(t.received)}${t.total > 0 ? ' / ${fmtMb(t.total)}' : ''}',
                    style: TextStyle(color: context.kc.muted, fontSize: 12.5)),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: t.total > 0 ? t.progress : null,
                minHeight: 8,
              ),
            ),
            if (t.error.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(t.error, style: const TextStyle(color: AppColors.red, fontSize: 13)),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: active
                      ? OutlinedButton.icon(
                          icon: const Icon(Icons.pause),
                          label: const Text('Pause'),
                          onPressed: () => DownloadManager.I.pause(t.id),
                        )
                      : FilledButton.icon(
                          icon: const Icon(Icons.play_arrow),
                          label: Text(t.state == DlState.failed ? 'Try again' : 'Resume'),
                          onPressed: () => DownloadManager.I.resume(t.id),
                        ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: () => DownloadManager.I.remove(t.id),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (t != null && t.state == DlState.done && _fileThere && (!installed || outdated || t.versionCode > have)) {
      return _primary(outdated ? 'Install update' : 'Install', Icons.install_mobile,
          () => installDownloaded(context, t));
    }
    if (installed && !outdated) {
      return Column(
        children: [
          _primary('Open', Icons.open_in_new, () async {
            final ok = await KStoreNative.openApp(s.package);
            if (!ok && context.mounted) showMessage(context, 'Could not open the app.');
          }),
        ],
      );
    }
    return _primary(
      outdated ? 'Update$size' : 'Download & Install$size',
      outdated ? Icons.system_update : Icons.download_rounded,
      _start,
    );
  }
}

String fmtMb(int bytes) {
  if (bytes <= 0) return '0 MB';
  final mb = bytes / 1048576;
  return mb >= 10 ? '${mb.round()} MB' : '${mb.toStringAsFixed(1)} MB';
}

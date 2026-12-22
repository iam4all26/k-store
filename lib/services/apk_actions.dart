import 'package:flutter/material.dart';
import 'package:kstore_native/kstore_native.dart';

import '../widgets/ui.dart';
import 'download_manager.dart';
import 'store_updates.dart';

/// Starts the system installer for a downloaded file and explains what is needed.
Future<void> installDownloaded(BuildContext context, DlTask t) async {
  final path = await DownloadManager.I.filePath(t);
  final r = await KStoreNative.installApk(path);
  if (!context.mounted) return;
  switch (r) {
    case 'started':
      // The phone shows its own install screen. We re-check when we come back.
      break;
    case 'needs_permission':
      showMessage(context,
          'Allow K-Store to install apps: switch on "Allow from this source", go back, then tap Install again.');
      break;
    case 'missing':
      showMessage(context, 'The downloaded file is gone. Download it again.');
      break;
    default:
      showMessage(context, 'Could not start the installer.');
  }
  StoreUpdates.I.recheck();
}

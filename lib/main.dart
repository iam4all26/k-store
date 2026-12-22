import 'package:flutter/material.dart';

import 'app/app.dart';
import 'config.dart';
import 'services/download_manager.dart';
import 'services/session.dart';
import 'theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.load();
  await ThemeController.load();
  runApp(const KStoreApp());
  // Restore a saved account in the background; the store opens without waiting.
  Session.I.load();
  DownloadManager.I.load();
}

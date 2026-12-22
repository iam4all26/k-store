import 'package:flutter/material.dart';
import 'package:kstore_native/kstore_native.dart';

/// Remembers whether the app follows the system, or is always light or dark.
class ThemeController {
  static const String _key = 'theme_mode';

  static final ValueNotifier<ThemeMode> mode =
      ValueNotifier<ThemeMode>(ThemeMode.system);

  static Future<void> load() async {
    final saved = await KStoreNative.getPref(_key);
    switch (saved) {
      case 'light':
        mode.value = ThemeMode.light;
      case 'dark':
        mode.value = ThemeMode.dark;
      default:
        mode.value = ThemeMode.system;
    }
  }

  static Future<void> set(ThemeMode value) async {
    mode.value = value;
    await KStoreNative.setPref(_key, value.name);
  }
}

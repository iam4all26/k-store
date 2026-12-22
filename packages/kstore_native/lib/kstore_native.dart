import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Small bridge to Android: saved settings, opening links, app version.
class KStoreNative {
  static const MethodChannel _methods = MethodChannel('com.kainuwa.kstore/native');

  static Future<String?> getPref(String key) async {
    try {
      return await _methods.invokeMethod<String>('getPref', {'key': key});
    } catch (_) {
      return null;
    }
  }

  static Future<void> setPref(String key, String value) async {
    try {
      await _methods.invokeMethod<bool>('setPref', {'key': key, 'value': value});
    } catch (_) {
      // The setting still applies for this session.
    }
  }

  static Future<void> removePref(String key) async {
    try {
      await _methods.invokeMethod<bool>('removePref', {'key': key});
    } catch (_) {}
  }

  /// Opens a web address (http or https) in the browser. Returns false if it failed.
  static Future<bool> openUrl(String url) async {
    try {
      return await _methods.invokeMethod<bool>('openUrl', {'url': url}) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Version name and build number of this app.
  static Future<({String name, int build})> appVersion() async {
    try {
      final m = await _methods.invokeMethod<Map<dynamic, dynamic>>('appVersion');
      return (
        name: (m?['name'] as String?) ?? '',
        build: (m?['code'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return (name: '', build: 0);
    }
  }

  /// Lets the user choose a file. The file is copied into the app's cache.
  /// Returns null when nothing was chosen.
  static Future<({String path, String name, int size})?> pickFile(
      List<String> mimeTypes) async {
    try {
      final m = await _methods
          .invokeMethod<Map<dynamic, dynamic>>('pickFile', {'types': mimeTypes});
      if (m == null) return null;
      return (
        path: (m['path'] as String?) ?? '',
        name: (m['name'] as String?) ?? 'file',
        size: (m['size'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  /// Folder inside the app where pictures (icons, screenshots) are kept offline.
  static Future<String?> imageCacheDir() async {
    try {
      return await _methods.invokeMethod<String>('iconCacheDir');
    } catch (_) {
      return null;
    }
  }

  /// Folder inside the app where downloaded files are kept.
  static Future<String?> downloadsDir() async {
    try {
      return await _methods.invokeMethod<String>('downloadsDir');
    } catch (_) {
      return null;
    }
  }

  /// Opens the system installer for a downloaded APK.
  /// Returns: started, needs_permission, missing or error.
  static Future<String> installApk(String path) async {
    try {
      return await _methods.invokeMethod<String>('installApk', {'path': path}) ?? 'error';
    } catch (_) {
      return 'error';
    }
  }

  /// Build number of each given package that is installed on this phone.
  static Future<Map<String, int>> installedVersions(List<String> packages) async {
    try {
      final m = await _methods.invokeMethod<Map<dynamic, dynamic>>(
          'installedVersions', {'packages': packages});
      final out = <String, int>{};
      m?.forEach((k, v) => out['$k'] = (v as num).toInt());
      return out;
    } catch (_) {
      return {};
    }
  }

  /// Opens an installed app. Returns false if it could not be opened.
  static Future<bool> openApp(String package) async {
    try {
      return await _methods.invokeMethod<bool>('openApp', {'package': package}) ?? false;
    } catch (_) {
      return false;
    }
  }

  static void log(String tag, String message) {
    debugPrint('[$tag] $message');
  }
}

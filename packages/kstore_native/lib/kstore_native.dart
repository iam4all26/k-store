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

  static void log(String tag, String message) {
    debugPrint('[$tag] $message');
  }
}

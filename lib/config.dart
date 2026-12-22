import 'package:flutter/services.dart';

/// Reads the store address from assets/config/api_url.txt.
class AppConfig {
  static const String defaultUrl = 'https://store.kainuwa.africa';
  static String baseUrl = defaultUrl;

  static Future<void> load() async {
    try {
      final text = await rootBundle.loadString('assets/config/api_url.txt');
      for (final raw in text.split('\n')) {
        final line = raw.trim();
        if (line.isNotEmpty && !line.startsWith('#')) {
          baseUrl = line.endsWith('/') ? line.substring(0, line.length - 1) : line;
          return;
        }
      }
    } catch (_) {
      // Keep the default address.
    }
  }
}

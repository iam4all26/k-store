import 'dart:async';
import 'dart:io';

import 'package:kstore_native/kstore_native.dart';

/// Keeps pictures (app icons, screenshots) on the phone after the first load,
/// so they show instantly and work offline. A changed icon has a new web
/// address on the server, so an updated icon is fetched again automatically.
class ImageStore {
  ImageStore._();

  static final Map<String, File> _known = {};
  static final Map<String, Future<File?>> _jobs = {};
  static String? _dir;

  /// Already on the phone? Returns it at once (no waiting).
  static File? cached(String url) => _known[url];

  static String _name(String url) {
    // FNV-1a hash of the address: same address, same file name.
    var h = 0xcbf29ce484222325;
    for (final b in url.codeUnits) {
      h ^= b;
      h = (h * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF;
    }
    final lower = url.toLowerCase().split('?').first;
    final ext = lower.endsWith('.png')
        ? 'png'
        : lower.endsWith('.webp')
            ? 'webp'
            : (lower.endsWith('.jpg') || lower.endsWith('.jpeg'))
                ? 'jpg'
                : 'img';
    return '${h.toUnsigned(64).toRadixString(16)}.$ext';
  }

  static Future<File?> fetch(String url) {
    final known = _known[url];
    if (known != null) return Future.value(known);
    return _jobs.putIfAbsent(url, () => _load(url).whenComplete(() => _jobs.remove(url)));
  }

  static Future<File?> _load(String url) async {
    try {
      _dir ??= await KStoreNative.imageCacheDir();
      final dir = _dir;
      if (dir == null) return null;
      final file = File('$dir/${_name(url)}');
      if (await file.exists() && await file.length() > 0) {
        _known[url] = file;
        return file;
      }
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
      try {
        final request = await client.getUrl(Uri.parse(url));
        final response = await request.close().timeout(const Duration(seconds: 30));
        final type = response.headers.contentType?.primaryType ?? '';
        if (response.statusCode != 200 || type != 'image') {
          await response.drain<void>();
          return null;
        }
        final tmp = File('${file.path}.tmp');
        final sink = tmp.openWrite();
        await response.pipe(sink);
        if (await tmp.length() == 0) {
          await tmp.delete();
          return null;
        }
        await tmp.rename(file.path);
        _known[url] = file;
        return file;
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return null;
    }
  }
}

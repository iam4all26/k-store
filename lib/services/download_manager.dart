import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:kstore_native/kstore_native.dart';

import '../models/models.dart';

enum DlState { downloading, paused, done, failed }

/// One download (an APK of one app).
class DlTask {
  DlTask({
    required this.id,
    required this.appId,
    required this.slug,
    required this.name,
    required this.icon,
    required this.version,
    required this.versionCode,
    required this.package,
    required this.url,
    required this.fileName,
    this.total = 0,
    this.received = 0,
    this.state = DlState.paused,
    this.error = '',
  });

  final String id;
  final int appId;
  final String slug;
  final String name;
  final String icon;
  final String version;
  final int versionCode;
  final String package;
  String url;
  final String fileName;
  int total;
  int received;
  DlState state;
  String error;

  double get progress => total > 0 ? (received / total).clamp(0.0, 1.0) : 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'appId': appId,
        'slug': slug,
        'name': name,
        'icon': icon,
        'version': version,
        'versionCode': versionCode,
        'package': package,
        'url': url,
        'fileName': fileName,
        'total': total,
        'received': received,
        'state': state.name,
        'error': error,
      };

  static DlTask? fromJson(dynamic j) {
    if (j is! Map) return null;
    try {
      return DlTask(
        id: '${j['id']}',
        appId: (j['appId'] as num?)?.toInt() ?? 0,
        slug: '${j['slug'] ?? ''}',
        name: '${j['name'] ?? ''}',
        icon: '${j['icon'] ?? ''}',
        version: '${j['version'] ?? ''}',
        versionCode: (j['versionCode'] as num?)?.toInt() ?? 0,
        package: '${j['package'] ?? ''}',
        url: '${j['url'] ?? ''}',
        fileName: '${j['fileName'] ?? 'app.apk'}',
        total: (j['total'] as num?)?.toInt() ?? 0,
        received: (j['received'] as num?)?.toInt() ?? 0,
        state: DlState.values.firstWhere(
          (e) => e.name == j['state'],
          orElse: () => DlState.paused,
        ),
        error: '${j['error'] ?? ''}',
      );
    } catch (_) {
      return null;
    }
  }
}

/// Downloads files inside the app (no system download manager, no browser).
/// Supports pause and resume. A download stops if Android closes the app;
/// it then shows as Paused and can be resumed from where it stopped.
class DownloadManager extends ChangeNotifier {
  DownloadManager._();
  static final DownloadManager I = DownloadManager._();

  static const _prefKey = 'downloads_v1';

  final List<DlTask> tasks = [];
  final Set<String> _stopFlags = {};
  final Set<String> _running = {};
  String? _dir;
  DateTime _lastNotify = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastSave = DateTime.fromMillisecondsSinceEpoch(0);

  DlTask? byId(String id) {
    for (final t in tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  static String taskId(int appId, String kind) => '${appId}_$kind';

  Future<String> _downloads() async {
    final d = _dir ?? await KStoreNative.downloadsDir();
    if (d == null) throw const FileSystemException('No storage folder');
    _dir = d;
    return d;
  }

  Future<String> filePath(DlTask t) async => '${await _downloads()}/${t.fileName}';

  Future<void> load() async {
    final raw = await KStoreNative.getPref(_prefKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw);
      if (list is List) {
        for (final j in list) {
          final t = DlTask.fromJson(j);
          if (t == null) continue;
          // After a restart nothing is really running any more.
          if (t.state == DlState.downloading) t.state = DlState.paused;
          tasks.add(t);
        }
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _save() async {
    _lastSave = DateTime.now();
    await KStoreNative.setPref(
        _prefKey, jsonEncode(tasks.map((t) => t.toJson()).toList()));
  }

  void _tick(DlTask t) {
    final now = DateTime.now();
    if (now.difference(_lastNotify).inMilliseconds > 250) {
      _lastNotify = now;
      notifyListeners();
    }
    if (now.difference(_lastSave).inSeconds >= 3) _save();
  }

  static String _safeName(String s) =>
      s.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');

  /// Starts (or restarts) the download of an app's APK.
  Future<void> start(AppDetail app, AppLink link) async {
    final s = app.summary;
    final id = taskId(s.id, link.kind);
    var t = byId(id);
    final ver = s.version.isEmpty ? '${s.versionCode}' : s.version;
    final fileName = _safeName('${s.slug}-$ver.apk');
    if (t != null && t.fileName != fileName) {
      // A newer version: forget the old file and start fresh.
      await remove(id, keepList: true);
      t = null;
    }
    if (t == null) {
      t = DlTask(
        id: id,
        appId: s.id,
        slug: s.slug,
        name: s.name,
        icon: s.icon,
        version: s.version,
        versionCode: s.versionCode,
        package: s.package,
        url: link.url,
        fileName: fileName,
      );
      tasks.insert(0, t);
    }
    t.url = link.url;
    if (t.state == DlState.done) {
      final f = File(await filePath(t));
      if (await f.exists()) {
        notifyListeners();
        return;
      }
      t.received = 0;
      t.total = 0;
    }
    t.state = DlState.downloading;
    t.error = '';
    notifyListeners();
    await _save();
    unawaited(_run(t));
  }

  Future<void> resume(String id) async {
    final t = byId(id);
    if (t == null || t.state == DlState.downloading || t.state == DlState.done) return;
    t.state = DlState.downloading;
    t.error = '';
    notifyListeners();
    await _save();
    unawaited(_run(t));
  }

  Future<void> pause(String id) async {
    final t = byId(id);
    if (t == null || t.state != DlState.downloading) return;
    _stopFlags.add(id);
  }

  /// Removes a download and its file.
  Future<void> remove(String id, {bool keepList = false}) async {
    final t = byId(id);
    if (t == null) return;
    _stopFlags.add(id);
    // Give a running download a moment to let go of the file.
    for (var i = 0; i < 20 && _running.contains(id); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    try {
      final base = await filePath(t);
      for (final p in [base, '$base.part']) {
        final f = File(p);
        if (await f.exists()) await f.delete();
      }
    } catch (_) {}
    tasks.removeWhere((x) => x.id == id);
    _stopFlags.remove(id);
    notifyListeners();
    if (!keepList) await _save();
  }

  Future<void> _run(DlTask t) async {
    if (_running.contains(t.id)) return;
    _running.add(t.id);
    _stopFlags.remove(t.id);
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    RandomAccessFile? raf;
    try {
      final finalPath = await filePath(t);
      final part = File('$finalPath.part');
      var have = await part.exists() ? await part.length() : 0;
      if (have != t.received) t.received = have;

      final request = await client.getUrl(Uri.parse(t.url));
      request.headers.set('Accept', '*/*');
      if (have > 0) request.headers.set('Range', 'bytes=$have-');
      final response = await request.close().timeout(const Duration(seconds: 30));

      final code = response.statusCode;
      if (code == 416 && have > 0) {
        // The partial file does not fit the server's file: start again.
        await response.drain<void>();
        await part.delete();
        t.received = 0;
        t.total = 0;
        t.state = DlState.paused;
        _running.remove(t.id);
        notifyListeners();
        await resume(t.id);
        return;
      }
      if (code != 200 && code != 206) {
        await response.drain<void>();
        throw _Fail('The store could not send the file (error $code).');
      }
      final type = response.headers.contentType?.mimeType ?? '';
      if (type == 'text/html') {
        await response.drain<void>();
        throw _Fail('This link is a web page, not a file. Use "Open in browser".');
      }
      if (code == 200 && have > 0) {
        // Server ignored the resume request: start from the beginning.
        have = 0;
        t.received = 0;
      }
      final len = response.contentLength; // -1 when unknown
      t.total = len >= 0 ? have + len : 0;

      raf = await part.open(mode: have > 0 ? FileMode.append : FileMode.write);
      var stopped = false;
      await for (final chunk in response) {
        await raf.writeFrom(chunk);
        t.received += chunk.length;
        _tick(t);
        if (_stopFlags.contains(t.id)) {
          stopped = true;
          break;
        }
      }
      await raf.close();
      raf = null;

      if (stopped) {
        t.state = DlState.paused;
      } else {
        if (t.total > 0 && t.received < t.total) {
          throw _Fail('The connection dropped. Tap Resume to continue.');
        }
        final done = File(finalPath);
        if (await done.exists()) await done.delete();
        await part.rename(finalPath);
        t.total = t.received;
        t.state = DlState.done;
      }
    } on _Fail catch (e) {
      t.state = DlState.failed;
      t.error = e.message;
    } on TimeoutException {
      t.state = DlState.paused;
      t.error = 'The store took too long to answer. Tap Resume.';
    } on SocketException {
      t.state = DlState.paused;
      t.error = 'No internet connection. Tap Resume when it is back.';
    } on HandshakeException {
      t.state = DlState.failed;
      t.error = 'Could not make a secure connection to the store.';
    } on FileSystemException {
      t.state = DlState.failed;
      t.error = 'Could not write the file. Is the phone storage full?';
    } on HttpException {
      t.state = DlState.paused;
      t.error = 'The connection dropped. Tap Resume to continue.';
    } catch (_) {
      t.state = DlState.failed;
      t.error = 'The download failed. Please try again.';
    } finally {
      try {
        await raf?.close();
      } catch (_) {}
      client.close(force: true);
      _running.remove(t.id);
      _stopFlags.remove(t.id);
      notifyListeners();
      await _save();
    }
  }
}

class _Fail implements Exception {
  _Fail(this.message);
  final String message;
}

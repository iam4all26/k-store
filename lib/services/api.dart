import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../config.dart';

class ApiException implements Exception {
  ApiException(this.message, this.status, [this.data]);
  final String message;
  final int status;
  final Map<String, dynamic>? data;
  @override
  String toString() => message;
}

/// Lets the user stop a running upload.
class UploadCancel {
  bool cancelled = false;
}

/// Talks to the store website (api/index.php). No outside packages.
class Api {
  static String? token;

  /// Called when the server says the saved sign-in is no longer valid.
  static void Function()? onSignedOut;

  static Future<Map<String, dynamic>> get(String route,
      {Map<String, String>? query}) {
    return _send('GET', route, query: query);
  }

  static Future<Map<String, dynamic>> post(String route,
      [Map<String, dynamic>? body]) {
    return _send('POST', route, body: body ?? <String, dynamic>{});
  }

  /// Uploads one file (multipart) with extra text fields. [onProgress] gets 0..1.
  static Future<Map<String, dynamic>> upload(
    String route, {
    required Map<String, String> fields,
    String? filePath,
    String? fileName,
    void Function(double)? onProgress,
  }) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/api/index.php')
        .replace(queryParameters: {'r': route});
    final boundary = '----kstore${DateTime.now().microsecondsSinceEpoch}';
    final head = StringBuffer();
    fields.forEach((k, v) {
      head.write('--$boundary\r\nContent-Disposition: form-data; name="$k"\r\n\r\n$v\r\n');
    });
    File? file;
    var fileHead = <int>[];
    var fileLen = 0;
    if (filePath != null) {
      file = File(filePath);
      final safe = (fileName ?? 'file').replaceAll('"', '_');
      fileHead = utf8.encode('--$boundary\r\nContent-Disposition: form-data; '
          'name="file"; filename="$safe"\r\n'
          'Content-Type: application/octet-stream\r\n\r\n');
      fileLen = await file.length();
    }
    final textHead = utf8.encode(head.toString());
    final tail = utf8.encode(file != null ? '\r\n--$boundary--\r\n' : '--$boundary--\r\n');
    final total = textHead.length + fileHead.length + fileLen + tail.length;

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.postUrl(uri);
      request.headers.set('Accept', 'application/json');
      final t = token;
      if (t != null) request.headers.set('X-Auth-Token', t);
      request.headers.set('Content-Type', 'multipart/form-data; boundary=$boundary');
      request.contentLength = total;
      request.add(textHead);
      if (file != null) {
        request.add(fileHead);
        var sent = 0;
        await for (final chunk in file.openRead()) {
          request.add(chunk);
          sent += chunk.length;
          onProgress?.call(fileLen == 0 ? 1 : sent / fileLen);
          await request.flush();
        }
      }
      request.add(tail);
      final response = await request.close().timeout(const Duration(minutes: 5));
      final text = await response.transform(utf8.decoder).join();
      dynamic data;
      try {
        data = jsonDecode(text);
      } catch (_) {
        data = null;
      }
      final ok = response.statusCode >= 200 && response.statusCode < 300;
      if (ok && data is Map<String, dynamic>) return data;
      if (response.statusCode == 401 && t != null) onSignedOut?.call();
      final msg = (data is Map && data['error'] is String)
          ? data['error'] as String
          : 'The store answered with an unexpected reply (${response.statusCode}).';
      throw ApiException(msg, response.statusCode);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('The upload took too long. Try again on a better connection.', 0);
    } on SocketException {
      throw ApiException('Upload interrupted: no internet connection.', 0);
    } on HandshakeException {
      throw ApiException('Could not make a secure connection to the store.', 0);
    } on FileSystemException {
      throw ApiException('Could not read the chosen file.', 0);
    } catch (_) {
      throw ApiException('Upload failed. Please try again.', 0);
    } finally {
      client.close(force: true);
    }
  }

  /// Uploads a big file (APK, Windows installer) in small pieces, so the web
  /// host's upload size limit does not matter. Retries dropped pieces and can
  /// be cancelled with [cancel]. [onProgress] gets bytes sent and total bytes.
  static Future<Map<String, dynamic>> uploadChunked({
    required int appId,
    required String kind,
    required String filePath,
    required String fileName,
    void Function(int sent, int total)? onProgress,
    UploadCancel? cancel,
  }) async {
    const chunkSize = 786432; // 768 KB
    final raf = await File(filePath).open();
    try {
      final total = await raf.length();
      if (total <= 0) throw ApiException('The chosen file is empty.', 0);
      final rnd = Random.secure();
      final uploadId =
          List.generate(20, (_) => rnd.nextInt(16).toRadixString(16)).join();
      var offset = 0;
      onProgress?.call(0, total);
      outer:
      while (true) {
        if (cancel?.cancelled == true) throw ApiException('Upload cancelled.', 0);
        await raf.setPosition(offset);
        final bytes = await raf.read(min(chunkSize, total - offset));
        final last = offset + bytes.length >= total;
        for (var attempt = 0;; attempt++) {
          try {
            final r = await _postBytes('admin_upload_chunk', {
              'id': '$appId',
              'kind': kind,
              'upload_id': uploadId,
              'offset': '$offset',
              'total': '$total',
              'last': last ? '1' : '0',
              'name': fileName,
            }, 'chunk', 'piece.bin', bytes);
            offset += bytes.length;
            onProgress?.call(offset, total);
            if (last) return r;
            continue outer;
          } on ApiException catch (e) {
            if (e.status == 409 && e.data?['have'] is num) {
              offset = (e.data!['have'] as num).toInt();
              continue outer;
            }
            if (e.status == 0 && attempt < 4 && cancel?.cancelled != true) {
              await Future<void>.delayed(Duration(seconds: 1 + attempt * 2));
              continue;
            }
            rethrow;
          }
        }
      }
    } finally {
      await raf.close();
    }
  }

  static Future<Map<String, dynamic>> _postBytes(String route,
      Map<String, String> fields, String fileField, String fileName, List<int> bytes) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/api/index.php')
        .replace(queryParameters: {'r': route});
    final boundary = '----kstore${DateTime.now().microsecondsSinceEpoch}';
    final head = StringBuffer();
    fields.forEach((k, v) {
      head.write('--$boundary\r\nContent-Disposition: form-data; name="$k"\r\n\r\n$v\r\n');
    });
    head.write('--$boundary\r\nContent-Disposition: form-data; '
        'name="$fileField"; filename="$fileName"\r\n'
        'Content-Type: application/octet-stream\r\n\r\n');
    final h = utf8.encode(head.toString());
    final tail = utf8.encode('\r\n--$boundary--\r\n');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.postUrl(uri);
      request.headers.set('Accept', 'application/json');
      final t = token;
      if (t != null) request.headers.set('X-Auth-Token', t);
      request.headers.set('Content-Type', 'multipart/form-data; boundary=$boundary');
      request.contentLength = h.length + bytes.length + tail.length;
      request.add(h);
      request.add(bytes);
      request.add(tail);
      final response = await request.close().timeout(const Duration(seconds: 60));
      final text = await response.transform(utf8.decoder).join();
      dynamic data;
      try {
        data = jsonDecode(text);
      } catch (_) {
        data = null;
      }
      final ok = response.statusCode >= 200 && response.statusCode < 300;
      if (ok && data is Map<String, dynamic>) return data;
      if (response.statusCode == 401 && t != null) onSignedOut?.call();
      final msg = (data is Map && data['error'] is String)
          ? data['error'] as String
          : 'The store answered with an unexpected reply (${response.statusCode}).';
      throw ApiException(
          msg, response.statusCode, data is Map<String, dynamic> ? data : null);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('The connection is too slow. Trying again...', 0);
    } on SocketException {
      throw ApiException('Connection lost. Check your internet.', 0);
    } on HandshakeException {
      throw ApiException('Could not make a secure connection to the store.', 0);
    } on HttpException {
      throw ApiException('Connection dropped. Trying again...', 0);
    } catch (_) {
      throw ApiException('Upload failed. Please try again.', 0);
    } finally {
      client.close(force: true);
    }
  }

  static Future<Map<String, dynamic>> _send(
    String method,
    String route, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final params = <String, String>{'r': route};
    if (query != null) params.addAll(query);
    final uri = Uri.parse('${AppConfig.baseUrl}/api/index.php')
        .replace(queryParameters: params);
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = method == 'GET'
          ? await client.getUrl(uri)
          : await client.postUrl(uri);
      request.headers.set('Accept', 'application/json');
      final t = token;
      if (t != null) request.headers.set('X-Auth-Token', t);
      if (body != null) {
        final bytes = utf8.encode(jsonEncode(body));
        request.headers.contentType = ContentType.json;
        request.headers.contentLength = bytes.length;
        request.add(bytes);
      }
      final response = await request.close().timeout(const Duration(seconds: 25));
      final text = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 25));
      dynamic data;
      try {
        data = jsonDecode(text);
      } catch (_) {
        data = null;
      }
      final ok = response.statusCode >= 200 && response.statusCode < 300;
      if (ok && data is Map<String, dynamic>) return data;
      if (response.statusCode == 401 && t != null && route != 'login') {
        onSignedOut?.call();
      }
      final msg = (data is Map && data['error'] is String)
          ? data['error'] as String
          : 'The store answered with an unexpected reply (${response.statusCode}).';
      throw ApiException(msg, response.statusCode);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('The store took too long to answer. Try again.', 0);
    } on SocketException {
      throw ApiException('No internet connection.', 0);
    } on HandshakeException {
      throw ApiException('Could not make a secure connection to the store.', 0);
    } catch (_) {
      throw ApiException('Something went wrong. Please try again.', 0);
    } finally {
      client.close(force: true);
    }
  }
}

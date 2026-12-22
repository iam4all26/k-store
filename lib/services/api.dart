import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../config.dart';

class ApiException implements Exception {
  ApiException(this.message, this.status);
  final String message;
  final int status;
  @override
  String toString() => message;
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

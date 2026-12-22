import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:kstore_native/kstore_native.dart';

import '../models/models.dart';
import 'api.dart';

/// Optional account. The store works without one; an account adds favorites,
/// comments and feedback. What a person can do (and which extra tools they see)
/// comes from the role the server sends. The server checks the role again on
/// every request, so hiding a screen is only a convenience, never the security.
class Session extends ChangeNotifier {
  Session._();
  static final Session I = Session._();

  UserInfo? user;

  bool get signedIn => user != null;
  bool get isStaff => user?.isStaff ?? false;
  bool get isAdmin => user?.isAdmin ?? false;

  Future<void> load() async {
    Api.onSignedOut = () {
      _clear();
    };
    final token = await KStoreNative.getPref('token');
    if (token == null || token.isEmpty) return;
    Api.token = token;
    // Show the saved account straight away (works offline), then confirm it.
    final cached = await KStoreNative.getPref('user');
    if (cached != null) {
      try {
        user = UserInfo.fromJson(jsonDecode(cached) as Map<String, dynamic>);
      } catch (_) {
        user = null;
      }
    }
    notifyListeners();
    await refresh();
  }

  /// Asks the server who this is (also picks up a changed role).
  Future<void> refresh() async {
    if (Api.token == null) return;
    try {
      final r = await Api.get('me');
      user = UserInfo.fromJson(Map<String, dynamic>.from(r['user'] as Map));
      await KStoreNative.setPref('user', jsonEncode(user!.toJson()));
      notifyListeners();
    } on ApiException catch (e) {
      if (e.status == 401 || e.status == 403) await _clear();
      // Offline or server trouble: keep the saved account.
    }
  }

  Future<void> signIn(String username, String password) async {
    final r = await Api.post('login', {'username': username, 'password': password});
    await _accept(r);
  }

  Future<void> register(
      String username, String password, String displayName, String email) async {
    final r = await Api.post('register', {
      'username': username,
      'password': password,
      'display_name': displayName,
      'email': email,
    });
    await _accept(r);
  }

  Future<void> _accept(Map<String, dynamic> r) async {
    final token = r['token'] as String;
    Api.token = token;
    user = UserInfo.fromJson(Map<String, dynamic>.from(r['user'] as Map));
    await KStoreNative.setPref('token', token);
    await KStoreNative.setPref('user', jsonEncode(user!.toJson()));
    notifyListeners();
  }

  Future<void> signOut() async {
    try {
      await Api.post('logout');
    } catch (_) {
      // Signing out on this phone is what matters.
    }
    await _clear();
  }

  Future<void> _clear() async {
    Api.token = null;
    user = null;
    await KStoreNative.removePref('token');
    await KStoreNative.removePref('user');
    notifyListeners();
  }

  Future<void> afterAccountDeleted() => _clear();
}

/// Lets screens tell each other that favorites changed.
class AppBus {
  static final ValueNotifier<int> favorites = ValueNotifier<int>(0);
}

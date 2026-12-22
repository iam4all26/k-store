import 'package:flutter/foundation.dart';
import 'package:kstore_native/kstore_native.dart';

import '../models/models.dart';
import 'api.dart';

/// What is installed on this phone, and which store apps have a newer version.
class StoreUpdates extends ChangeNotifier {
  StoreUpdates._();
  static final StoreUpdates I = StoreUpdates._();

  /// package name -> installed build number (only installed packages).
  final Map<String, int> installed = {};
  final Set<String> _watched = {};

  List<AppSummary> apps = []; // store apps that have a package name
  bool loading = false;
  String? error;

  int installedCode(String package) => installed[package] ?? 0;

  bool hasUpdate(AppSummary a) =>
      a.package.isNotEmpty &&
      installed.containsKey(a.package) &&
      a.versionCode > (installed[a.package] ?? 0);

  List<AppSummary> get updates => apps.where(hasUpdate).toList();
  List<AppSummary> get upToDate =>
      apps.where((a) => installed.containsKey(a.package) && !hasUpdate(a)).toList();

  /// Looks up these packages on the phone (used by the detail page).
  Future<void> lookup(List<String> packages) async {
    final list = packages.where((p) => p.isNotEmpty).toList();
    if (list.isEmpty) return;
    _watched.addAll(list);
    final found = await KStoreNative.installedVersions(list);
    var changed = false;
    for (final p in list) {
      final v = found[p];
      if (v == null) {
        if (installed.remove(p) != null) changed = true;
      } else if (installed[p] != v) {
        installed[p] = v;
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  /// Re-checks every package we know about (call when the app comes back to the front).
  Future<void> recheck() => lookup(_watched.toList());

  /// Loads the store list and checks it against the phone.
  Future<void> refresh() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final r = await Api.get('apps');
      apps = asMapList(r['apps'])
          .map(AppSummary.fromJson)
          .where((a) => a.package.isNotEmpty && a.platforms.contains('android'))
          .toList();
      await lookup(apps.map((a) => a.package).toList());
    } on ApiException catch (e) {
      error = e.message;
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}

import 'package:flutter/material.dart';

import '../services/download_manager.dart';
import '../services/store_updates.dart';
import '../services/update_checker.dart';
import 'account_screen.dart';
import 'categories_screen.dart';
import 'downloads_screen.dart';
import 'home_screen.dart';
import 'updates_screen.dart';

/// Bottom navigation: Home, Categories, Downloads, Updates, Profile.
/// Favorites and Manage (staff only) are opened from Profile.
class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> with WidgetsBindingObserver {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    StoreUpdates.I.refresh();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) UpdateChecker.run(context);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the system installer: see what is installed now.
    if (state == AppLifecycleState.resumed) StoreUpdates.I.refresh();
  }

  Widget _badge(int n, Widget icon) {
    if (n <= 0) return icon;
    return Badge(label: Text('$n'), child: icon);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([DownloadManager.I, StoreUpdates.I]),
      builder: (context, _) {
        final active = DownloadManager.I.tasks
            .where((t) => t.state == DlState.downloading)
            .length;
        final updates = StoreUpdates.I.updates.length;
        final pages = <Widget>[
          const HomeScreen(),
          const CategoriesScreen(),
          const DownloadsScreen(),
          const UpdatesScreen(),
          const AccountScreen(),
        ];
        return Scaffold(
          body: IndexedStack(index: _index, children: pages),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Home',
              ),
              const NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(Icons.grid_view_rounded),
                label: 'Categories',
              ),
              NavigationDestination(
                icon: _badge(active, const Icon(Icons.download_outlined)),
                selectedIcon: _badge(active, const Icon(Icons.download)),
                label: 'Downloads',
              ),
              NavigationDestination(
                icon: _badge(updates, const Icon(Icons.system_update_outlined)),
                selectedIcon: _badge(updates, const Icon(Icons.system_update)),
                label: 'Updates',
              ),
              const NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}

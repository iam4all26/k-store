import 'package:flutter/material.dart';

import '../services/session.dart';
import '../services/update_checker.dart';
import 'account_screen.dart';
import 'admin_home_screen.dart';
import 'favorites_screen.dart';
import 'categories_screen.dart';
import 'home_screen.dart';

/// Bottom navigation. The Admin tab only exists when the signed-in account's
/// role is admin or moderator; everyone else never sees it.
class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) UpdateChecker.run(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Session.I,
      builder: (context, _) {
        final staff = Session.I.isStaff;
        final pages = <Widget>[
          const HomeScreen(),
          const CategoriesScreen(),
          const FavoritesScreen(),
          const AccountScreen(),
          if (staff) const AdminHomeScreen(),
        ];
        final index = _index >= pages.length ? 0 : _index;
        return Scaffold(
          body: IndexedStack(index: index, children: pages),
          bottomNavigationBar: NavigationBar(
            selectedIndex: index,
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
              const NavigationDestination(
                icon: Icon(Icons.favorite_border),
                selectedIcon: Icon(Icons.favorite),
                label: 'Favorites',
              ),
              const NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
              ),
              if (staff)
                const NavigationDestination(
                  icon: Icon(Icons.dashboard_customize_outlined),
                  selectedIcon: Icon(Icons.dashboard_customize),
                  label: 'Manage',
                ),
            ],
          ),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';

import '../screens/splash_screen.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';

class KStoreApp extends StatelessWidget {
  const KStoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'K-Store',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          home: const SplashScreen(),
        );
      },
    );
  }
}

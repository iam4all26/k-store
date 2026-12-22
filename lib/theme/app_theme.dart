import 'package:flutter/material.dart';

class AppColors {
  // Kept from step 1 (still used by older files).
  static const Color background = Color(0xFF0B0B1E);
  static const Color surface = Color(0xFF15153A);
  static const Color blue = Color(0xFF2E7BFF);
  static const Color cyan = Color(0xFF22D3EE);
  static const Color purple = Color(0xFF8B5CF6);
  static const Color textMuted = Color(0xFFA9AACB);

  // Mock-up design colors.
  static const Color purpleDark = Color(0xFF5B21B6);
  static const Color ink = Color(0xFF1E1B4B);
  static const Color muted = Color(0xFF6B6A8A);
  static const Color sheet = Color(0xFFF5F3FF);
  static const Color border = Color(0xFFE4DFFB);
  static const Color green = Color(0xFF16A34A);
  static const Color red = Color(0xFFEF4444);

  static const LinearGradient pageGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF2A0F6B), Color(0xFF5B21B6), Color(0xFF7C3AED)],
  );

  /// Page background for the home screen in dark and light mode.
  static const LinearGradient homeDark = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF241274), Color(0xFF0D0928)],
    stops: [0.0, 0.55],
  );
  static const LinearGradient homeLight = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFE9E2FF), Color(0xFFF7F4FF)],
    stops: [0.0, 0.55],
  );

  static const LinearGradient homeGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF0B0820), Color(0xFF2A0F6B), Color(0xFF5B21B6)],
    stops: [0.0, 0.45, 1.0],
  );
}

/// Colors that change between light and dark mode.
class KPalette {
  const KPalette({
    required this.ink,
    required this.muted,
    required this.sheet,
    required this.border,
    required this.card,
  });

  final Color ink; // main text
  final Color muted; // secondary text and icons
  final Color sheet; // page background
  final Color border;
  final Color card; // cards and input fields

  static const KPalette light = KPalette(
    ink: AppColors.ink,
    muted: AppColors.muted,
    sheet: AppColors.sheet,
    border: AppColors.border,
    card: Colors.white,
  );

  static const KPalette dark = KPalette(
    ink: Color(0xFFF3F0FF),
    muted: Color(0xFFB3AEDB),
    sheet: Color(0xFF0D0928),
    border: Color(0xFF352C7A),
    card: Color(0xFF1A1448),
  );
}

extension KPaletteContext on BuildContext {
  /// Colors for the current light or dark theme.
  KPalette get kc =>
      Theme.of(this).brightness == Brightness.dark ? KPalette.dark : KPalette.light;
}

class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.purpleDark,
      brightness: Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.sheet,
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFE4DFFB),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.purple,
      brightness: Brightness.dark,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: KPalette.dark.sheet,
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: KPalette.dark.card,
        indicatorColor: const Color(0xFF4C2FB8),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

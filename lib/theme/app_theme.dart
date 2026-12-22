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
  /// The K-Store purple. Material's own purple is greyish, so every control
  /// below is set to this colour on purpose.
  static const Color brandLight = Color(0xFF6D28D9);
  static const Color brandDark = Color(0xFF8B5CF6);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final dark = b == Brightness.dark;
    final pal = dark ? KPalette.dark : KPalette.light;
    final primary = dark ? brandDark : brandLight;
    final scheme = ColorScheme.fromSeed(seedColor: brandLight, brightness: b).copyWith(
      primary: primary,
      onPrimary: Colors.white,
      secondary: primary,
      surfaceTint: Colors.transparent,
      outline: pal.border,
      error: AppColors.red,
    );
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    Color faded(Set<WidgetState> st, Color c) =>
        st.contains(WidgetState.disabled) ? c.withAlpha(110) : c;

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Poppins',
      colorScheme: scheme,
      scaffoldBackgroundColor: pal.sheet,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: primary,
        selectionHandleColor: primary,
        selectionColor: primary.withAlpha(70),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith((st) => faded(st, primary)),
          side: WidgetStateProperty.resolveWith(
              (st) => BorderSide(color: faded(st, primary), width: 1.6)),
          shape: WidgetStatePropertyAll(shape),
          textStyle: const WidgetStatePropertyAll(
              TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          minimumSize: const WidgetStatePropertyAll(Size(64, 44)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((st) => faded(st, primary)),
          foregroundColor: const WidgetStatePropertyAll(Colors.white),
          shape: WidgetStatePropertyAll(shape),
          textStyle: const WidgetStatePropertyAll(
              TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          minimumSize: const WidgetStatePropertyAll(Size(64, 44)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith((st) => faded(st, primary)),
          textStyle: const WidgetStatePropertyAll(TextStyle(fontWeight: FontWeight.w700)),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: primary.withAlpha(45),
        circularTrackColor: primary.withAlpha(45),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((st) =>
            st.contains(WidgetState.selected) ? primary : pal.border),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((st) =>
            st.contains(WidgetState.selected) ? primary : Colors.transparent),
        checkColor: const WidgetStatePropertyAll(Colors.white),
        side: BorderSide(color: primary, width: 1.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      radioTheme: RadioThemeData(fillColor: WidgetStatePropertyAll(primary)),
      chipTheme: const ChipThemeData(showCheckmark: false),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF2A0F6B),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14.5),
        shape: shape,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: pal.card,
        shape: shape,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: pal.card,
        indicatorColor: primary.withAlpha(dark ? 90 : 36),
        iconTheme: WidgetStateProperty.resolveWith((st) => IconThemeData(
            color: st.contains(WidgetState.selected) ? primary : pal.muted)),
        labelTextStyle: WidgetStateProperty.resolveWith((st) => TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: st.contains(WidgetState.selected) ? primary : pal.muted,
            )),
      ),
    );
  }
}

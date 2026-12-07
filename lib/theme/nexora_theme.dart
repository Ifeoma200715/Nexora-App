import 'package:material_ui/material_ui.dart';

/// Color tokens and Material 3 dark theme for Nexora.
class NexoraColors {
  NexoraColors._();

  static const Color navyBackground = Color(0xFF090F24);
  static const Color navySurface = Color(0xFF111A38);
  static const Color navySurfaceElevated = Color(0xFF172247);
  static const Color navyCardBorder = Color(0xFF283666);

  static const Color deepPurple = Color(0xFF6B4EFF);
  static const Color electricPurple = Color(0xFF8B6EFF);
  static const Color indigoGlow = Color(0xFF3E2D9C);

  static const Color activeSpeakerCyan = Color(0xFF38BDF8);
  static const Color liveGreen = Color(0xFF22C55E);
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color dangerRed = Color(0xFFEF4444);

  static const Color textPrimary = Color(0xFFF4F6FF);
  static const Color textSecondary = Color(0xFFA7B3D6);
  static const Color textMuted = Color(0xFF7280AA);

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF1A2552),
      Color(0xFF281C59),
      Color(0xFF131936),
    ],
  );

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFF5D3FD3),
      Color(0xFF7B5CFF),
    ],
  );

  static const LinearGradient classroomStageGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF0E1630),
      Color(0xFF090E21),
    ],
  );
}

/// Builds the Material 3 theme used across Android and Windows.
ThemeData buildNexoraTheme() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: NexoraColors.deepPurple,
    brightness: Brightness.dark,
  ).copyWith(
    primary: NexoraColors.electricPurple,
    onPrimary: Colors.white,
    secondary: NexoraColors.activeSpeakerCyan,
    onSecondary: NexoraColors.navyBackground,
    surface: NexoraColors.navySurface,
    onSurface: NexoraColors.textPrimary,
    error: NexoraColors.dangerRed,
    onError: Colors.white,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: NexoraColors.navyBackground,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: NexoraColors.textPrimary,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: NexoraColors.textPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
    ),
    cardTheme: CardThemeData(
      color: NexoraColors.navySurface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: NexoraColors.navyCardBorder, width: 1),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: NexoraColors.navySurface,
      indicatorColor: NexoraColors.deepPurple.withValues(alpha: 0.28),
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: selected
              ? NexoraColors.textPrimary
              : NexoraColors.textSecondary,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected
              ? NexoraColors.electricPurple
              : NexoraColors.textSecondary,
        );
      }),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: NexoraColors.navySurfaceElevated,
      hintStyle: const TextStyle(color: NexoraColors.textMuted),
      labelStyle: const TextStyle(color: NexoraColors.textSecondary),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: NexoraColors.navyCardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: NexoraColors.navyCardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: NexoraColors.electricPurple,
          width: 1.5,
        ),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: NexoraColors.deepPurple,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: NexoraColors.textPrimary,
        side: const BorderSide(color: NexoraColors.navyCardBorder),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: NexoraColors.navySurfaceElevated,
      selectedColor: NexoraColors.deepPurple.withValues(alpha: 0.35),
      side: const BorderSide(color: NexoraColors.navyCardBorder),
      labelStyle: const TextStyle(
        color: NexoraColors.textPrimary,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: NexoraColors.navySurfaceElevated,
      contentTextStyle: const TextStyle(color: NexoraColors.textPrimary),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

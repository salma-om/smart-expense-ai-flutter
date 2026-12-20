import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color ink = Color(0xFF19314D);

  static const Color muted = Color(0xFF708096);

  static const Color blue = Color(0xFF365DDD);

  static const Color blueSoft = Color(0xFFEAF0FF);

  static const Color navy = Color(0xFF244681);

  static const Color navyDeep = Color(0xFF173354);

  static const Color paper = Color(0xFFF5F7FC);

  static const Color line = Color(0xFFE7EBF3);

  static const Color divider = Color(0xFFEDF0F6);

  static const Color red = Color(0xFFB63851);

  static const Color redSoft = Color(0xFFFFF0F3);

  static const Color redLine = Color(0xFFEFD2D9);

  static const Color green = Color(0xFF16755E);

  static const Color orange = Color(0xFFC2761F);

  static const Color rail = Color(0xFFEDF0F7);
}

class AppContextColors {
  const AppContextColors();

  Color get ink => AppColors.ink;
  Color get muted => AppColors.muted;
  Color get blue => AppColors.blue;
  Color get blueSoft => AppColors.blueSoft;
  Color get navy => AppColors.navy;
  Color get navyDeep => AppColors.navyDeep;
  Color get paper => AppColors.paper;
  Color get line => AppColors.line;
  Color get divider => AppColors.divider;
  Color get red => AppColors.red;
  Color get redSoft => AppColors.redSoft;
  Color get redLine => AppColors.redLine;
  Color get green => AppColors.green;
  Color get orange => AppColors.orange;
  Color get rail => AppColors.rail;

  /// Fond des cartes et barres (blanc pur, comme la maquette).
  Color get surface => Colors.white;
}

/// Raccourci `context.colors.<couleur>` utilisé dans tous les écrans.
extension AppColorsOnContext on BuildContext {
  AppContextColors get colors => const AppContextColors();
}

/// Thème Material 3 de l'application.
class AppTheme {
  AppTheme._();

  /// Thème clair unique du projet.
  static ThemeData light() {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: AppColors.blue,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.blue,
      onPrimary: Colors.white,
      primaryContainer: AppColors.blueSoft,
      onPrimaryContainer: AppColors.blue,
      secondary: AppColors.navy,
      onSecondary: Colors.white,
      surface: Colors.white,
      onSurface: AppColors.ink,
      error: AppColors.red,
      onError: Colors.white,
      outline: AppColors.line,
      outlineVariant: AppColors.line,
    );

    final TextTheme base = ThemeData(useMaterial3: true).textTheme;

    // Échelle typographique compacte, fidèle à la maquette.
    final TextTheme text = base.copyWith(
      displaySmall: const TextStyle(
        fontSize: 42,
        fontWeight: FontWeight.w600,
        letterSpacing: -1.9,
        height: 1.15,
        color: AppColors.ink,
        fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
      ),
      headlineSmall: const TextStyle(
        fontSize: 27,
        fontWeight: FontWeight.w700,
        letterSpacing: -1,
        height: 1.2,
        color: AppColors.ink,
      ),
      titleLarge: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: AppColors.ink,
      ),
      titleMedium: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: AppColors.ink,
      ),
      titleSmall: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      bodyLarge: const TextStyle(
        fontSize: 14,
        height: 1.5,
        color: AppColors.ink,
      ),
      bodyMedium: const TextStyle(
        fontSize: 13,
        height: 1.45,
        color: AppColors.ink,
      ),
      bodySmall: const TextStyle(
        fontSize: 11,
        height: 1.5,
        color: AppColors.muted,
      ),
      labelSmall: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        color: AppColors.muted,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.paper,
      textTheme: text,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.paper,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          letterSpacing: -0.2,
        ),
      ),
      // Toasts : sombres, arrondis et flottants, comme la maquette.
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: TextStyle(fontSize: 12, color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(13)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.blue,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.blue,
          side: const BorderSide(color: AppColors.line),
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

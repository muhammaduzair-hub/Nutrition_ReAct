import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Flat green theme. Values and contrast ratios: see
/// docs/superpowers/specs/2026-12-08-dashboard-backend-design.md ("Visual design").
class AppTheme {
  AppTheme._();

  static final ThemeData light = _build(
    const ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xFF047857),
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFFD1FAE5),
      onPrimaryContainer: Color(0xFF047857),
      secondary: Color(0xFF047857),
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Color(0xFFD1FAE5),
      onSecondaryContainer: Color(0xFF047857),
      tertiary: Color(0xFFEA580C),
      onTertiary: Color(0xFFFFFFFF),
      tertiaryContainer: Color(0xFFFFEDD5),
      onTertiaryContainer: Color(0xFFC2410C),
      error: Color(0xFFB91C1C),
      onError: Color(0xFFFFFFFF),
      surface: Color(0xFFFFFFFF),
      onSurface: Color(0xFF0F172A),
      onSurfaceVariant: Color(0xFF475569),
      outline: Color(0xFF64748B),
      outlineVariant: Color(0xFFD5EBE3),
    ),
    scaffold: const Color(0xFFECFDF5),
  );

  static final ThemeData dark = _build(
    const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF34D399),
      onPrimary: Color(0xFF052E22),
      primaryContainer: Color(0xFF0F3D30),
      onPrimaryContainer: Color(0xFF6EE7B7),
      secondary: Color(0xFF34D399),
      onSecondary: Color(0xFF052E22),
      secondaryContainer: Color(0xFF0F3D30),
      onSecondaryContainer: Color(0xFF6EE7B7),
      tertiary: Color(0xFFFB923C),
      onTertiary: Color(0xFF2A1303),
      tertiaryContainer: Color(0xFF3A2312),
      onTertiaryContainer: Color(0xFFFDBA74),
      error: Color(0xFFF87171),
      onError: Color(0xFF2A0A0A),
      surface: Color(0xFF16251F),
      onSurface: Color(0xFFE6F4EF),
      onSurfaceVariant: Color(0xFF94A3B8),
      outline: Color(0xFF7C8B9A),
      outlineVariant: Color(0xFF24382F),
    ),
    scaffold: const Color(0xFF0F1A17),
  );

  static ThemeData _build(ColorScheme c, {required Color scaffold}) {
    final base = ThemeData(brightness: c.brightness)
        .textTheme
        .apply(bodyColor: c.onSurface, displayColor: c.onSurface);
    final body = GoogleFonts.barlowTextTheme(base);
    TextStyle? heading(TextStyle? s) => GoogleFonts.barlowCondensed(
          textStyle: s,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    final text = body.copyWith(
      displaySmall: heading(body.displaySmall),
      headlineLarge: heading(body.headlineLarge),
      headlineMedium: heading(body.headlineMedium),
      headlineSmall: heading(body.headlineSmall),
      titleLarge: heading(body.titleLarge),
      bodyLarge: body.bodyLarge?.copyWith(fontSize: 16),
      bodyMedium: body.bodyMedium?.copyWith(fontSize: 16),
    );

    OutlineInputBorder field(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: c,
      scaffoldBackgroundColor: scaffold,
      textTheme: text,
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: c.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        errorStyle: const TextStyle(fontSize: 14),
        border: field(c.outline, 1),
        enabledBorder: field(c.outline, 1),
        focusedBorder: field(c.primary, 2),
        errorBorder: field(c.error, 2),
        focusedErrorBorder: field(c.error, 2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: text.titleLarge,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: c.surface,
        selectedItemColor: c.primary,
        unselectedItemColor: c.onSurfaceVariant,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scaffold,
        indicatorColor: c.primaryContainer,
        selectedIconTheme: IconThemeData(color: c.onPrimaryContainer),
        unselectedIconTheme: IconThemeData(color: c.onSurfaceVariant),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ── Brand Colors ──────────────────────────────────────────────
  static const Color primary        = Color(0xFFFF5722);
  static const Color primaryDark    = Color(0xFFE64A19);
  static const Color primaryLight   = Color(0xFFFFCCBC);
  static const Color accent         = Color(0xFFFFA000);
  static const Color success        = Color(0xFF4CAF50);
  static const Color error          = Color(0xFFE53935);

  // Light palette
  static const Color lightBg        = Color(0xFFFAFAFA);
  static const Color lightSurface   = Color(0xFFFFFFFF);
  static const Color lightCard      = Color(0xFFFFFFFF);
  static const Color lightText      = Color(0xFF1A1A2E);
  static const Color lightSubtext   = Color(0xFF6B7280);
  static const Color lightDivider   = Color(0xFFE5E7EB);

  // Dark palette
  static const Color darkBg         = Color(0xFF0F0F23);
  static const Color darkSurface    = Color(0xFF1A1A2E);
  static const Color darkCard       = Color(0xFF16213E);
  static const Color darkText       = Color(0xFFF9FAFB);
  static const Color darkSubtext    = Color(0xFF9CA3AF);
  static const Color darkDivider    = Color(0xFF374151);

  // ── Text Styles ───────────────────────────────────────────────
  static TextStyle headline1(BuildContext context) => GoogleFonts.poppins(
        fontSize: 28, fontWeight: FontWeight.bold,
        color: _textColor(context));

  static TextStyle headline2(BuildContext context) => GoogleFonts.poppins(
        fontSize: 22, fontWeight: FontWeight.w700,
        color: _textColor(context));

  static TextStyle headline3(BuildContext context) => GoogleFonts.poppins(
        fontSize: 18, fontWeight: FontWeight.w600,
        color: _textColor(context));

  static TextStyle body1(BuildContext context) => GoogleFonts.poppins(
        fontSize: 15, fontWeight: FontWeight.normal,
        color: _textColor(context));

  static TextStyle body2(BuildContext context) => GoogleFonts.poppins(
        fontSize: 13, fontWeight: FontWeight.normal,
        color: _subtextColor(context));

  static TextStyle caption(BuildContext context) => GoogleFonts.poppins(
        fontSize: 11, fontWeight: FontWeight.w500,
        color: _subtextColor(context));

  static TextStyle button() => GoogleFonts.poppins(
        fontSize: 15, fontWeight: FontWeight.w600,
        color: Colors.white, letterSpacing: 0.5);

  // ── Theme Data ────────────────────────────────────────────────
  static ThemeData lightTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.light,
        primary: primary,
        secondary: accent,
        surface: lightSurface,
        background: lightBg,
        error: error,
      ),
      scaffoldBackgroundColor: lightBg,
      textTheme: GoogleFonts.poppinsTextTheme(),
      appBarTheme: AppBarTheme(
        backgroundColor: lightSurface,
        foregroundColor: lightText,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 18, fontWeight: FontWeight.w700,
          color: lightText),
        iconTheme: const IconThemeData(color: lightText),
      ),
      cardTheme: CardThemeData(
        color: lightCard,
        elevation: 2,
        shadowColor: Colors.black.withOpacity(0.08),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(
              horizontal: 24, vertical: 14),
          textStyle: button(),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightDivider.withOpacity(0.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 18, vertical: 14),
        hintStyle: GoogleFonts.poppins(
            color: lightSubtext, fontSize: 14),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: lightDivider,
        selectedColor: primary,
        labelStyle: GoogleFonts.poppins(fontSize: 12),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: lightSurface,
        selectedItemColor: primary,
        unselectedItemColor: lightSubtext,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      dividerColor: lightDivider,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: lightText,
        contentTextStyle: GoogleFonts.poppins(
            color: Colors.white, fontSize: 13),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static ThemeData darkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.dark,
        primary: primary,
        secondary: accent,
        surface: darkSurface,
        background: darkBg,
        error: error,
      ),
      scaffoldBackgroundColor: darkBg,
      textTheme: GoogleFonts.poppinsTextTheme(
          ThemeData(brightness: Brightness.dark).textTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: darkSurface,
        foregroundColor: darkText,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 18, fontWeight: FontWeight.w700,
          color: darkText),
        iconTheme: const IconThemeData(color: darkText),
      ),
      cardTheme: CardThemeData(
        color: darkCard,
        elevation: 4,
        shadowColor: Colors.black.withOpacity(0.3),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(
              horizontal: 24, vertical: 14),
          textStyle: button(),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 18, vertical: 14),
        hintStyle: GoogleFonts.poppins(
            color: darkSubtext, fontSize: 14),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: darkCard,
        selectedColor: primary,
        labelStyle: GoogleFonts.poppins(
            fontSize: 12, color: darkText),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: darkSurface,
        selectedItemColor: primary,
        unselectedItemColor: darkSubtext,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      dividerColor: darkDivider,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: darkCard,
        contentTextStyle: GoogleFonts.poppins(
            color: darkText, fontSize: 13),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────
  static Color _textColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? darkText
          : lightText;

  static Color _subtextColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? darkSubtext
          : lightSubtext;

  // ── Decorations ───────────────────────────────────────────────
  static BoxDecoration gradientCard() => BoxDecoration(
        gradient: const LinearGradient(
          colors: [primary, primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      );

  static BoxShadow softShadow() => BoxShadow(
        color: Colors.black.withOpacity(0.08),
        blurRadius: 12, offset: const Offset(0, 4));

  static BoxShadow coloredShadow() => BoxShadow(
        color: primary.withOpacity(0.3),
        blurRadius: 16, offset: const Offset(0, 6));
}

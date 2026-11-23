import 'package:flutter/material.dart';

/// Tema dan Palet Warna ColorFit sesuai Desain Mockup.
/// Gaya: Modern, bersih, ramah, sudut membulat besar (radius 20-28),
/// latar belakang gradasi lavender muda ke putih, aksen ungu gradasi (#8E5BC9 ke #6B3FA8).
class AppTheme {
  // Palet Warna Utama
  static const Color primaryGradientStart = Color(0xFF8E5BC9);
  static const Color primaryGradientEnd = Color(0xFF6B3FA8);

  static const Color bgGradientTop = Color(0xFFF6F1FD);
  static const Color bgGradientBottom = Color(0xFFFFFFFF);

  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFE9DCF8);

  static const Color textNavy = Color(0xFF1E1F35);
  static const Color textMuted = Color(0xFF7A7993);
  static const Color textLight = Color(0xFF9E9DB5);

  static const Color fieldBg = Color(0xFFF7F2FD);
  static const Color fieldBorder = Color(0xFFE5D5F8);

  static const Color accentWarm = Color(0xFFD97736);
  static const Color accentCool = Color(0xFF3B72C4);
  static const Color accentNeutral = Color(0xFF7E57C2);

  static const Color success = Color(0xFF2E7D32);
  static const Color error = Color(0xFFD32F2F);

  // Gradasi Utama untuk Tombol dan Badge
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryGradientStart, primaryGradientEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient bgGradient = LinearGradient(
    colors: [bgGradientTop, bgGradientBottom],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // ThemeData Terpusat (Mode Terang Saja)
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: primaryGradientStart,
      scaffoldBackgroundColor: bgGradientBottom,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryGradientStart,
        primary: primaryGradientStart,
        secondary: primaryGradientEnd,
        surface: cardBg,
        background: bgGradientBottom,
      ),
      fontFamily: null, // Menggunakan font sistem modern default
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: textNavy),
        titleTextStyle: TextStyle(
          color: textNavy,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: cardBorder, width: 1.2),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fieldBg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: fieldBorder, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: fieldBorder, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: primaryGradientStart, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: error, width: 1.2),
        ),
        hintStyle: const TextStyle(color: textLight, fontSize: 14),
      ),
    );
  }
}

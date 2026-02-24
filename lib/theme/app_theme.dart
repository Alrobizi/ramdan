import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Brand Colors - High End Islamic Aesthetic
  static const Color primaryEmerald = Color(0xFF0D5D40); // Deep Emerald Green
  static const Color secondaryEmerald = Color(0xFF147A55); // Lighter Emerald
  static const Color primaryGold = Color(0xFFD4AF37); // Classic Gold
  static const Color accentGold = Color(0xFFF3D576); // Light Gold/Creamy Gold
  static const Color backgroundCream = Color(
    0xFFF7F4E9,
  ); // Soft Cream/Off-White
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF1A1A1A); // Almost Black
  static const Color textGrey = Color(0xFF666666);
  static const Color glassWhite = Color(
    0x99FFFFFF,
  ); // Semi-transparent white for glassmorphism

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: false,
      scaffoldBackgroundColor: backgroundCream,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryEmerald,
        primary: primaryEmerald,
        onPrimary: Colors.white,
        secondary: primaryGold,
        onSecondary: Colors.white,
        surface: surfaceWhite,
        onSurface: textDark,
        tertiary: accentGold,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: primaryEmerald),
        actionsIconTheme: IconThemeData(color: primaryEmerald),
      ),
      textTheme: TextTheme(
        headlineLarge: GoogleFonts.cairo(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: primaryEmerald,
          height: 1.2,
        ),
        headlineMedium: GoogleFonts.cairo(
          fontSize: 26,
          fontWeight: FontWeight.bold,
          color: textDark,
          height: 1.2,
        ),
        titleLarge: GoogleFonts.cairo(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: textDark,
        ),
        titleMedium: GoogleFonts.cairo(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: textDark,
        ),
        bodyLarge: GoogleFonts.cairo(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: textDark,
        ),
        bodyMedium: GoogleFonts.cairo(
          fontSize: 14,
          fontWeight: FontWeight.normal,
          color: textGrey,
        ),
        labelSmall: GoogleFonts.cairo(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: textGrey,
          letterSpacing: 0.5,
        ),
        displayLarge: GoogleFonts.cairo(
          // For countdown timer
          fontSize: 48,
          fontWeight: FontWeight.bold,
          color: primaryEmerald,
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceWhite,
        elevation: 0, // Flat for modern look, we'll add custom shadows
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        margin: EdgeInsets.zero,
      ),
      iconTheme: const IconThemeData(color: primaryEmerald, size: 24),
    );
  }
}

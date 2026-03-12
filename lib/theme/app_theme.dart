// lib/theme/app_theme.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const accent      = Color(0xFF3B6CF7);
  static const accentDark  = Color(0xFF2952D9);
  static const accentLight = Color(0xFFEEF2FF);
  static const green       = Color(0xFF16A34A);
  static const greenLight  = Color(0xFFDCFCE7);
  static const red         = Color(0xFFDC2626);
  static const redLight    = Color(0xFFFEE2E2);
  static const orange      = Color(0xFFEA580C);
  static const orangeLight = Color(0xFFFFEDD5);
  static const yellow      = Color(0xFFCA8A04);
  static const yellowLight = Color(0xFFFEF9C3);
  static const purple      = Color(0xFF7C3AED);
  static const purpleLight = Color(0xFFEDE9FE);
  static const bg          = Color(0xFFF4F6FB);
  static const white       = Color(0xFFFFFFFF);
  static const text        = Color(0xFF111827);
  static const textSub     = Color(0xFF6B7280);
  static const textFaint   = Color(0xFF9CA3AF);
  static const border      = Color(0xFFE5E7EB);
  static const border2     = Color(0xFFF3F4F6);
  static const sidebar     = Color(0xFF1E2433);
}

class AppTheme {
  static ThemeData get theme => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.accent, surface: AppColors.bg),
    scaffoldBackgroundColor: AppColors.bg,
    textTheme: GoogleFonts.outfitTextTheme(),
    cardTheme: CardThemeData(
      color: AppColors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.accent, width: 1.5)),
      hintStyle: GoogleFonts.outfit(color: AppColors.textFaint, fontSize: 13),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 13),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1),
  );
}

import 'package:flutter/material.dart';

class AppColors {
  // Individual portal accent — matches web --ind-accent
  static const Color primary = Color(0xFF0F766E);
  static const Color primaryLight = Color(0xFFE3F4F1);

  // Corporate portal accent — matches web --corp-accent
  static const Color corpAccent = Color(0xFFD97706);

  // Seller panel accent (Phase 4): amber-700 filled with white text in light,
  // amber-500 filled with [sellerOnAccentDark] text in dark (AA contrast both).
  static const Color sellerAccentLight = Color(0xFFB45309);
  static const Color sellerAccentDark = Color(0xFFF59E0B);
  static const Color sellerOnAccentDark = Color(0xFF16181D);

  // Light surfaces
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0x14000000);

  // Dark surfaces
  static const Color darkBackground = Color(0xFF16181D);
  static const Color darkSurface = Color(0xFF1F2229);
  static const Color darkCard = Color(0xFF2E323B);
  static const Color darkBorder = Color(0x14FFFFFF);

  // Text — matches web tokens
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);

  // Semantic
  static const Color error = Color(0xFFDC2626);
  static const Color warning = Color(0xFFD97706);
  static const Color success = Color(0xFF059669);
}

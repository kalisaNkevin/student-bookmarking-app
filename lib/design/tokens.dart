// Design tokens — monochrome (black/white) with a single cyan primary (#0891B2).
// Gradients use the brand slate gradient where depth is needed.
import 'package:flutter/material.dart';

class Spacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xl2 = 24;
  static const double xl3 = 32;
  static const double xl4 = 40;
  static const double xl5 = 48;
}

class Radii {
  static const double sm = 4;
  static const double md = 8;
  static const double lg = 12;
  static const double xl = 16;
  static const double full = 999;
}

/// The one brand color used across the app.
const Color kPrimary = Color(0xFF0891B2);

/// Brand slate gradient (linear-gradient(135deg, #0f172a, #1e293b, rgba(22,78,99,.8))).
const List<Color> kSlateGradient = [
  Color(0xFF0F172A),
  Color(0xFF1E293B),
  Color(0xCC164E63),
];

class AppType {
  static const h1 = TextStyle(fontSize: 32, fontWeight: FontWeight.w700, height: 38 / 32);
  static const h2 = TextStyle(fontSize: 28, fontWeight: FontWeight.w700, height: 34 / 28);
  static const h3 = TextStyle(fontSize: 24, fontWeight: FontWeight.w700, height: 30 / 24);
  static const sh1 = TextStyle(fontSize: 20, fontWeight: FontWeight.w600, height: 26 / 20);
  static const sh2 = TextStyle(fontSize: 18, fontWeight: FontWeight.w600, height: 24 / 18);
  static const body = TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 24 / 16);
  static const bodyMedium = TextStyle(fontSize: 15, fontWeight: FontWeight.w500, height: 22 / 15);
  static const caption = TextStyle(fontSize: 13, fontWeight: FontWeight.w400, height: 18 / 13);
  static const captionMedium = TextStyle(fontSize: 12, fontWeight: FontWeight.w500, height: 16 / 12);
  static const label = TextStyle(fontSize: 11, fontWeight: FontWeight.w600, height: 14 / 11, letterSpacing: 0.5);
}

/// Color scheme — only black/white neutrals + the cyan primary.
class AppColors {
  final List<Color> backgroundGradient;
  final Color surface;
  final Color surfaceSecondary;
  final Color text;
  final Color textSecondary;
  final Color textTertiary;
  final Color border;
  final Color borderLight;
  final Color accent;
  final Color accentLight;
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;
  final Color textOnAccent;
  final Color disabled;
  final Color disabledText;

  const AppColors({
    required this.backgroundGradient,
    required this.surface,
    required this.surfaceSecondary,
    required this.text,
    required this.textSecondary,
    required this.textTertiary,
    required this.border,
    required this.borderLight,
    required this.accent,
    required this.accentLight,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.textOnAccent,
    required this.disabled,
    required this.disabledText,
  });

  // Light: white surfaces, near-black text, cyan primary. Subtle gray gradient.
  static const light = AppColors(
    backgroundGradient: [Color(0xFFFFFFFF), Color(0xFFF1F5F9)],
    surface: Color(0xFFFFFFFF),
    surfaceSecondary: Color(0xFFF1F5F9),
    text: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textTertiary: Color(0xFF94A3B8),
    border: Color(0xFFE2E8F0),
    borderLight: Color(0xFFF1F5F9),
    accent: kPrimary,
    accentLight: Color(0x140891B2), // ~8%
    success: kPrimary,
    warning: kPrimary,
    danger: Color(0xFF0F172A), // destructive = strong near-black (on-palette)
    info: kPrimary,
    textOnAccent: Color(0xFFFFFFFF),
    disabled: Color(0xFFE2E8F0),
    disabledText: Color(0xFF94A3B8),
  );

  // Dark: the brand slate gradient, white text, cyan primary.
  static const dark = AppColors(
    backgroundGradient: kSlateGradient,
    surface: Color(0xCC1E293B), // translucent so the gradient reads through
    surfaceSecondary: Color(0xFF1E293B),
    text: Color(0xFFF8FAFC),
    textSecondary: Color(0xFF94A3B8),
    textTertiary: Color(0xFF64748B),
    border: Color(0xFF334155),
    borderLight: Color(0xFF1E293B),
    accent: kPrimary,
    accentLight: Color(0x330891B2), // ~20%
    success: kPrimary,
    warning: kPrimary,
    danger: Color(0xFFF8FAFC), // destructive = near-white in dark
    info: kPrimary,
    textOnAccent: Color(0xFFFFFFFF),
    disabled: Color(0xFF334155),
    disabledText: Color(0xFF64748B),
  );
}

/// Neutral elevation — soft black shadows (no colored glows).
class AppShadows {
  static List<BoxShadow> sm = const [
    BoxShadow(color: Color(0x14000000), offset: Offset(0, 2), blurRadius: 6),
  ];
  static List<BoxShadow> md = const [
    BoxShadow(color: Color(0x1A000000), offset: Offset(0, 4), blurRadius: 12),
  ];
  static List<BoxShadow> lg = const [
    BoxShadow(color: Color(0x1F000000), offset: Offset(0, 6), blurRadius: 16),
  ];
  static List<BoxShadow> xl = const [
    BoxShadow(color: Color(0x29000000), offset: Offset(0, 8), blurRadius: 20),
  ];
}

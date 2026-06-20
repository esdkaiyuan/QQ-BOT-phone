import 'package:flutter/material.dart';

/// App-wide design tokens
class AppColors {
  // Primary brand color - soft blue
  static const Color primary = Color(0xFF5B8DEF);
  static const Color primaryLight = Color(0xFF8AB4F8);
  static const Color primaryDark = Color(0xFF3A6EC5);
  static const Color primaryContainer = Color(0xFFE8F1FB);

  // Semantic colors
  static const Color success = Color(0xFF34A853);
  static const Color successContainer = Color(0xFFE6F4EA);
  static const Color warning = Color(0xFFFBBC04);
  static const Color warningContainer = Color(0xFFFFF8E1);
  static const Color error = Color(0xFFEA4335);
  static const Color errorContainer = Color(0xFFFCE8E6);

  // Neutrals
  static const Color bgPrimary = Color(0xFFF7F8FA);
  static const Color bgSecondary = Color(0xFFF0F1F5);
  static const Color bgCard = Color(0xFFFFFFFF);
  static const Color bgCardHover = Color(0xFFFAFBFC);

  static const Color textPrimary = Color(0xFF1A1D26);
  static const Color textSecondary = Color(0xFF5F6368);
  static const Color textTertiary = Color(0xFF9AA0A6);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  static const Color borderLight = Color(0xFFE8ECF0);
  static const Color borderMedium = Color(0xFFD2D5DA);
  static const Color divider = Color(0xFFEEF0F2);

  // Accent
  static const Color accentPurple = Color(0xFF8B5CF6);
  static const Color accentTeal = Color(0xFF14B8A6);
  static const Color accentOrange = Color(0xFFF97316);
}

class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;
}

class AppRadius {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double full = 999.0;
}

class AppElevation {
  static const double none = 0.0;
  static const double low = 1.0;
  static const double medium = 2.0;
  static const double high = 4.0;
  static const double card = 0.5;
}

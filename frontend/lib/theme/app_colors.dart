import 'package:flutter/material.dart';

/// Futuristic / Cyberpunk Dashboard Design System - Color Palette
/// Primary: Neon Cyan (#00F0FF), Background: Deep Navy (#081017), Accent: Neon Pink (#FF3366)
class AppColors {
  AppColors._();

  // Brand & Primary Colors — Futuristic Neon
  static const Color primary = Color(0xFF00F0FF);
  static const Color primaryLight = Color(0xFF5CF5FF);
  static const Color primaryDark = Color(0xFF00A3FF);

  // Dark theme primary
  static const Color primaryDarkTheme = Color(0xFF00F0FF);

  // Secondary/Accent — Neon Pink/Magenta
  static const Color secondary = Color(0xFFFF3366);
  static const Color secondaryLight = Color(0xFFFF6B93);
  static const Color secondaryDark = Color(0xFFCC2952);

  // Accent
  static const Color accent = Color(0xFFFF3366);

  // Semantic Colors
  static const Color success = Color(0xFF00FF9D); // Neon Green
  static const Color successLight = Color(0xFF66FFC4);
  static const Color successDark = Color(0xFF00CC7E);

  static const Color warning = Color(0xFFFFC700);
  static const Color warningLight = Color(0xFFFFD84D);
  static const Color warningDark = Color(0xFFCC9F00);

  static const Color danger = Color(0xFFFF3366);
  static const Color dangerLight = Color(0xFFFF6B93);
  static const Color dangerDark = Color(0xFFCC2952);

  static const Color info = Color(0xFF00A3FF);
  static const Color infoLight = Color(0xFF4DBEFF);
  static const Color infoDark = Color(0xFF0082CC);

  static const Color error = Color(0xFFFF3366);
  static const Color errorLight = Color(0xFFFF6B93);
  static const Color errorDark = Color(0xFFCC2952);

  // Backgrounds - Futuristic Deep Navy
  static const Color backgroundLight = Color(0xFF081017); // Forcing dark aesthetic
  static const Color backgroundDark = Color(0xFF081017);

  static const Color surfaceLight = Color(0xFF101F2B);
  static const Color surfaceDark = Color(0xFF101F2B);

  // Text Colors
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF8BA6BC);
  static const Color textTertiary = Color(0xFF4A6074);
  static const Color textDisabled = Color(0xFF2C3E50);

  // Slate Palette Aliases
  static const Color slate50 = Color(0xFFF8FAFC);
  static const Color slate100 = Color(0xFFF1F5F9);
  static const Color slate200 = Color(0xFFE2E8F0);
  static const Color slate300 = Color(0xFFCBD5E1);
  static const Color slate400 = Color(0xFF94A3B8);
  static const Color slate500 = Color(0xFF64748B);
  static const Color slate600 = Color(0xFF475569);
  static const Color slate700 = Color(0xFF334155);
  static const Color slate800 = Color(0xFF1E293B);
  static const Color slate900 = Color(0xFF0F172A);

  // Border Colors
  static const Color borderLight = Color(0xFF1A3347);
  static const Color borderDefault = Color(0xFF1A3347);
  static const Color borderDark = Color(0xFF1A3347);
  static const Color borderActive = Color(0xFF00F0FF);

  // Divider Colors
  static const Color divider = Color(0xFF1A3347);

  // Status Badge Colors (Using opacities for glowing borders)
  static const Color statusCompletedBg = Color(0x1A00FF9D); // 10% Opacity
  static const Color statusCompletedText = Color(0xFF00FF9D);

  static const Color statusPendingBg = Color(0x00000000); // Transparent (outline style)
  static const Color statusPendingText = Color(0xFFFFC700);
  static const Color statusPendingBorder = Color(0xFFFFC700);

  static const Color statusInProgressBg = Color(0x1A00F0FF); // 10% Opacity
  static const Color statusInProgressText = Color(0xFF00F0FF);

  static const Color statusFailedBg = Color(0x1AFF3366); // 10% Opacity
  static const Color statusFailedText = Color(0xFFFF3366);

  // Overlay Colors
  static const Color overlay = Color(0x40081017);
  static const Color overlayDark = Color(0x60081017);

  // Shadow Colors (Using cyan/blue for glows)
  static const Color shadow = Color(0x2000F0FF);
  static const Color shadowMedium = Color(0x4000F0FF);
  static const Color shadowStrong = Color(0x6000F0FF);

  // Input Field Colors
  static const Color inputBackground = Color(0xFF0A151D);
  static const Color inputBorder = Color(0xFF1A3347);
  static const Color inputBorderFocused = primary;
  static const Color inputText = Color(0xFFFFFFFF);

  // Button Colors
  static const Color buttonPrimaryBg = primary;
  static const Color buttonPrimaryText = Color(0xFF081017); // Dark navy text on cyan
  static const Color buttonSecondaryBg = Color(0x1A00F0FF);
  static const Color buttonSecondaryText = Color(0xFF00F0FF);

  // ============================================
  // DARK THEME COLORS (Mirrors Light because of strict dark aesthetic)
  // ============================================

  // Dark Theme Semantic Colors
  static const Color successDarkTheme = Color(0xFF00FF9D); 
  static const Color warningDarkTheme = Color(0xFFFFC700); 
  static const Color dangerDarkTheme = Color(0xFFFF3366); 

  // Dark Theme Backgrounds
  static const Color backgroundDarkTheme = Color(0xFF081017);
  static const Color surfaceDarkTheme = Color(0xFF101F2B);
  static const Color surfaceVariantDark = Color(0xFF162A3B);

  // Dark Theme Text Colors
  static const Color textPrimaryDark = Color(0xFFFFFFFF);
  static const Color textSecondaryDark = Color(0xFF8BA6BC);
  static const Color textTertiaryDark = Color(0xFF4A6074);
  static const Color textDisabledDark = Color(0xFF2C3E50);

  // Dark Theme Border Colors
  static const Color borderLightDark = Color(0xFF1A3347);
  static const Color borderDefaultDark = Color(0xFF1A3347);
  static const Color dividerDark = Color(0xFF1A3347);

  // Dark Theme Status Badge Colors
  static const Color statusInProgressBgDark = Color(0x1A00F0FF);
  static const Color statusInProgressTextDark = Color(0xFF00F0FF);
  static const Color statusInProgressBorderDark = Color(0x4000F0FF);

  static const Color statusCompletedBgDark = Color(0x1A00FF9D);
  static const Color statusCompletedTextDark = Color(0xFF00FF9D);
  static const Color statusCompletedBorderDark = Color(0x4000FF9D);

  static const Color statusFailedBgDark = Color(0x1AFF3366);
  static const Color statusFailedTextDark = Color(0xFFFF3366);
  static const Color statusFailedBorderDark = Color(0x40FF3366);

  static const Color statusPendingBgDark = Color(0x00000000); // Transparent
  static const Color statusPendingTextDark = Color(0xFFFFC700);
  static const Color statusPendingBorderDark = Color(0xFFFFC700);

  // Dark Theme Input Colors
  static const Color inputBackgroundDark = Color(0xFF0A151D);
  static const Color inputBorderDark = Color(0xFF1A3347);
  static const Color inputBorderFocusedDark = secondary;
  static const Color inputTextDark = Color(0xFFFFFFFF);

  // Dark Theme Button Colors
  static const Color buttonPrimaryBgDark = primary; 
  static const Color buttonPrimaryTextDark = Color(0xFF081017);
  static const Color buttonSecondaryBgDark = Color(0x00000000);
  static const Color buttonSecondaryBorderDark = Color(0xFF00F0FF);
  static const Color buttonSecondaryTextDark = Color(0xFF00F0FF);

  // Dark Theme Overlay Colors
  static const Color overlayDarkTheme = Color(0x80081017);
  static const Color scrimDark = Color(0xB3081017);
}

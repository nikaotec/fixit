import 'package:flutter/material.dart';

/// Cobalt Enterprise Design System - Color Palette
/// Primary: Cobalt Blue (#0047AB)
/// Secondary: Slate Grey (#708090)
/// Dark Theme: #121212 background, #1E1E26 surfaces
class AppColors {
  AppColors._();

  // Brand & Primary Colors — Cobalt Blue
  static const Color primary = Color(0xFF0047AB);
  static const Color primaryLight = Color(0xFF3D7DD9);
  static const Color primaryDark = Color(0xFF003080);

  // Dark theme primary
  static const Color primaryDarkTheme = Color(0xFF4D94FF);

  // Secondary — Slate Grey
  static const Color secondary = Color(0xFF708090);
  static const Color secondaryLight = Color(0xFF9AABB8);
  static const Color secondaryDark = Color(0xFF4A5568);

  // Accent — Amber (reserved for Pending status & Alerts)
  static const Color accent = Color(0xFFFFBF00);

  // Semantic Colors
  static const Color success = Color(0xFF2ECC71); // Emerald Green
  static const Color successLight = Color(0xFF7DDEAA);
  static const Color successDark = Color(0xFF1FA855);

  static const Color warning = Color(0xFFFFBF00); // Amber
  static const Color warningLight = Color(0xFFFFD54F);
  static const Color warningDark = Color(0xFFE6AC00);

  static const Color danger = Color(0xFFE74C3C); // Alert Red
  static const Color dangerLight = Color(0xFFEE8377);
  static const Color dangerDark = Color(0xFFC0392B);

  static const Color info = Color(0xFF3498DB);
  static const Color infoLight = Color(0xFF6DB3E8);
  static const Color infoDark = Color(0xFF2176AE);

  // Neutral Colors - Light Theme
  static const Color backgroundLight = Color(0xFFF0F0F3);
  static const Color backgroundDark = Color(0xFF121212);

  static const Color surfaceLight = Color(0xFFF0F0F3);
  static const Color surfaceDark = Color(0xFF1E1E26);

  // Text Colors - Light Theme
  static const Color textPrimary = Color(0xFF0D151C);
  static const Color textSecondary = Color(0xFF49779C);
  static const Color textTertiary = Color(0xFF64748B);
  static const Color textDisabled = Color(0xFF94A3B8);

  // Border Colors
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color borderDefault = Color(0xFFCBD5E1);
  static const Color borderDark = Color(0xFF94A3B8);

  // Divider Colors
  static const Color divider = Color(0xFFF1F5F9);

  // Status Badge Colors — Light Theme
  static const Color statusCompletedBg = Color(0xFFD5F5E3);
  static const Color statusCompletedText = Color(0xFF1FA855);

  static const Color statusPendingBg = Color(
    0x00000000,
  ); // Transparent (outline style)
  static const Color statusPendingText = Color(0xFFE6AC00);
  static const Color statusPendingBorder = Color(0xFFFFBF00); // Amber outline

  static const Color statusInProgressBg = Color(0xFFD6E4F0);
  static const Color statusInProgressText = Color(0xFF0047AB);

  static const Color statusFailedBg = Color(0xFFFDEDEC);
  static const Color statusFailedText = Color(0xFFC0392B);

  // Overlay Colors
  static const Color overlay = Color(0x1A000000);
  static const Color overlayDark = Color(0x33000000);

  // Shadow Colors
  static const Color shadow = Color(0x0D000000);
  static const Color shadowMedium = Color(0x1A000000);
  static const Color shadowStrong = Color(0x33000000);

  // Input Field Colors
  static const Color inputBackground = Color(0xFFFFFFFF);
  static const Color inputBorder = Color(0xFFE2E8F0);
  static const Color inputBorderFocused = primary;
  static const Color inputText = Color(0xFF0F172A);

  // Button Colors
  static const Color buttonPrimaryBg = primary;
  static const Color buttonPrimaryText = Color(0xFFFFFFFF);
  static const Color buttonSecondaryBg = Color(0xFFF1F5F9);
  static const Color buttonSecondaryText = Color(0xFF0D151C);

  // Slate Palette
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

  // ============================================
  // DARK THEME COLORS — Cobalt Enterprise
  // ============================================

  // Dark Theme Semantic Colors
  static const Color successDarkTheme = Color(0xFF2ECC71);
  static const Color warningDarkTheme = Color(0xFFFFBF00);
  static const Color dangerDarkTheme = Color(0xFFE74C3C);

  // Dark Theme Backgrounds
  static const Color backgroundDarkTheme = Color(0xFF121212);
  static const Color surfaceDarkTheme = Color(0xFF1E1E26);

  // Dark Theme Text Colors
  static const Color textPrimaryDark = Color(0xFFFFFFFF);
  static const Color textSecondaryDark = Color(0xFF92ADC9);
  static const Color textTertiaryDark = Color(0xFF556B82);
  static const Color textDisabledDark = Color(0xFF3D4F5F);

  // Dark Theme Border Colors
  static const Color borderLightDark = Color(0xFF2A3446);
  static const Color borderDefaultDark = Color(0xFF1F2937);
  static const Color dividerDark = Color(0x0DFFFFFF);

  // Dark Theme Status Badge Colors
  static const Color statusInProgressBgDark = Color(0x330047AB);
  static const Color statusInProgressTextDark = Color(0xFF4D94FF);
  static const Color statusInProgressBorderDark = Color(0x4D0047AB);

  static const Color statusCompletedBgDark = Color(0x332ECC71);
  static const Color statusCompletedTextDark = Color(0xFF2ECC71);
  static const Color statusCompletedBorderDark = Color(0x4D2ECC71);

  static const Color statusFailedBgDark = Color(0x33E74C3C);
  static const Color statusFailedTextDark = Color(0xFFE74C3C);
  static const Color statusFailedBorderDark = Color(0x4DE74C3C);

  static const Color statusPendingBgDark = Color(
    0x00000000,
  ); // Transparent (outline)
  static const Color statusPendingTextDark = Color(0xFFFFBF00);
  static const Color statusPendingBorderDark = Color(
    0xFFFFBF00,
  ); // Amber outline

  // Dark Theme Input Colors
  static const Color inputBackgroundDark = Color(0xFF1E1E26);
  static const Color inputBorderDark = Color(0x00000000);
  static const Color inputBorderFocusedDark = primaryDarkTheme;
  static const Color inputTextDark = Color(0xFFFFFFFF);

  // Dark Theme Button Colors
  static const Color buttonPrimaryBgDark = primaryDarkTheme;
  static const Color buttonPrimaryTextDark = Color(0xFFFFFFFF);
  static const Color buttonSecondaryBgDark = Color(0x00000000);
  static const Color buttonSecondaryBorderDark = Color(0xFF2A3446);
  static const Color buttonSecondaryTextDark = Color(0xFFFFFFFF);

  // Dark Theme Overlay Colors
  static const Color overlayDarkTheme = Color(0x1AFFFFFF);
  static const Color scrimDark = Color(0x80000000);
}

import 'package:flutter/material.dart';

/// Hume Smart Home Dark Premium Design System - Color Palette
/// Primary: Vibrant Orange (#FF6D00), Background: True Black (#0D0D0D)
class AppColors {
  AppColors._();

  // Brand & Primary Colors — Vibrant Orange
  static const Color primary = Color(0xFFFF6D00);
  static const Color primaryLight = Color(0xFFFF9100);
  static const Color primaryDark = Color(0xFFE65100);

  // Dark theme primary
  static const Color primaryDarkTheme = Color(0xFFFF6D00);

  // Secondary/Accent — Warm Coral
  static const Color secondary = Color(0xFFFF8A65);
  static const Color secondaryLight = Color(0xFFFFAB91);
  static const Color secondaryDark = Color(0xFFE64A19);

  // Accent
  static const Color accent = Color(0xFFFF6D00);

  // Semantic Colors
  static const Color success = Color(0xFF4CAF50); // Material Green
  static const Color successLight = Color(0xFF81C784);
  static const Color successDark = Color(0xFF388E3C);

  static const Color warning = Color(0xFFFFC107); // Amber
  static const Color warningLight = Color(0xFFFFD54F);
  static const Color warningDark = Color(0xFFFFA000);

  static const Color danger = Color(0xFFF44336); // Red
  static const Color dangerLight = Color(0xFFE57373);
  static const Color dangerDark = Color(0xFFD32F2F);

  static const Color info = Color(0xFF42A5F5); // Blue
  static const Color infoLight = Color(0xFF90CAF9);
  static const Color infoDark = Color(0xFF1E88E5);

  static const Color error = Color(0xFFF44336);
  static const Color errorLight = Color(0xFFE57373);
  static const Color errorDark = Color(0xFFD32F2F);

  // Backgrounds - True Black
  static const Color backgroundLight = Color(0xFF0D0D0D); // Forcing dark aesthetic
  static const Color backgroundDark = Color(0xFF0D0D0D);

  static const Color surfaceLight = Color(0xFF1A1A1A); // Charcoal
  static const Color surfaceDark = Color(0xFF1A1A1A);

  // Glassmorphism
  static const Color glassBackground = Color(0x0DFFFFFF); // 5% white
  static const Color glassBorder = Color(0x14FFFFFF); // 8% white
  static const Color glassHighlight = Color(0x1AFFFFFF); // 10% white
  static const Color cardElevated = Color(0xFF242424); // Elevated charcoal
  static const Color surfaceContainer = Color(0xFF1F1F1F);

  // Text Colors
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF9E9E9E); // Neutral Gray
  static const Color textTertiary = Color(0xFF616161); // Muted Gray
  static const Color textDisabled = Color(0xFF424242);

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
  static const Color borderLight = Color(0xFF2A2A2A);
  static const Color borderDefault = Color(0xFF2A2A2A);
  static const Color borderDark = Color(0xFF333333);
  static const Color borderActive = Color(0xFFFF6D00);

  // Divider Colors
  static const Color divider = Color(0xFF2A2A2A);

  // Status Badge Colors (Using 15% opacities for backgrounds, 100% for text)
  static const Color statusCompletedBg = Color(0x264CAF50); // 15% Opacity
  static const Color statusCompletedText = Color(0xFF4CAF50);

  static const Color statusPendingBg = Color(0x00000000); // Transparent (outline style)
  static const Color statusPendingText = Color(0xFFFFC107);
  static const Color statusPendingBorder = Color(0xFFFFC107);

  static const Color statusInProgressBg = Color(0x26FF6D00); // 15% Opacity
  static const Color statusInProgressText = Color(0xFFFF6D00);

  static const Color statusFailedBg = Color(0x26F44336); // 15% Opacity
  static const Color statusFailedText = Color(0xFFF44336);

  // Overlay Colors
  static const Color overlay = Color(0x800D0D0D);
  static const Color overlayDark = Color(0xB30D0D0D);

  // Shadow Colors (Using orange tints)
  static const Color shadow = Color(0x20FF6D00);
  static const Color shadowMedium = Color(0x40FF6D00);
  static const Color shadowStrong = Color(0x60FF6D00);

  // Input Field Colors
  static const Color inputBackground = Color(0xFF141414);
  static const Color inputBorder = Color(0xFF2A2A2A);
  static const Color inputBorderFocused = primary;
  static const Color inputText = Color(0xFFFFFFFF);

  // Button Colors
  static const Color buttonPrimaryBg = primary;
  static const Color buttonPrimaryText = Color(0xFF0D0D0D); // Dark text on orange
  static const Color buttonSecondaryBg = Color(0x26FF6D00); // 15% orange
  static const Color buttonSecondaryText = Color(0xFFFF6D00);

  // ============================================
  // DARK THEME COLORS (Mirrors Light because of strict dark aesthetic)
  // ============================================

  // Dark Theme Semantic Colors
  static const Color successDarkTheme = Color(0xFF4CAF50); 
  static const Color warningDarkTheme = Color(0xFFFFC107); 
  static const Color dangerDarkTheme = Color(0xFFF44336); 

  // Dark Theme Backgrounds
  static const Color backgroundDarkTheme = Color(0xFF0D0D0D);
  static const Color surfaceDarkTheme = Color(0xFF1A1A1A);
  static const Color surfaceVariantDark = Color(0xFF1F1F1F);

  // Dark Theme Text Colors
  static const Color textPrimaryDark = Color(0xFFFFFFFF);
  static const Color textSecondaryDark = Color(0xFF9E9E9E);
  static const Color textTertiaryDark = Color(0xFF616161);
  static const Color textDisabledDark = Color(0xFF424242);

  // Dark Theme Border Colors
  static const Color borderLightDark = Color(0xFF2A2A2A);
  static const Color borderDefaultDark = Color(0xFF2A2A2A);
  static const Color dividerDark = Color(0xFF2A2A2A);

  // Dark Theme Status Badge Colors
  static const Color statusInProgressBgDark = Color(0x26FF6D00);
  static const Color statusInProgressTextDark = Color(0xFFFF6D00);
  static const Color statusInProgressBorderDark = Color(0x40FF6D00);

  static const Color statusCompletedBgDark = Color(0x264CAF50);
  static const Color statusCompletedTextDark = Color(0xFF4CAF50);
  static const Color statusCompletedBorderDark = Color(0x404CAF50);

  static const Color statusFailedBgDark = Color(0x26F44336);
  static const Color statusFailedTextDark = Color(0xFFF44336);
  static const Color statusFailedBorderDark = Color(0x40F44336);

  static const Color statusPendingBgDark = Color(0x00000000); // Transparent
  static const Color statusPendingTextDark = Color(0xFFFFC107);
  static const Color statusPendingBorderDark = Color(0xFFFFC107);

  // Dark Theme Input Colors
  static const Color inputBackgroundDark = Color(0xFF141414);
  static const Color inputBorderDark = Color(0xFF2A2A2A);
  static const Color inputBorderFocusedDark = secondary;
  static const Color inputTextDark = Color(0xFFFFFFFF);

  // Dark Theme Button Colors
  static const Color buttonPrimaryBgDark = primary; 
  static const Color buttonPrimaryTextDark = Color(0xFF0D0D0D);
  static const Color buttonSecondaryBgDark = Color(0x00000000);
  static const Color buttonSecondaryBorderDark = Color(0xFFFF6D00);
  static const Color buttonSecondaryTextDark = Color(0xFFFF6D00);

  // Dark Theme Overlay Colors
  static const Color overlayDarkTheme = Color(0x800D0D0D);
  static const Color scrimDark = Color(0xB30D0D0D);
}


import 'package:flutter/material.dart';

/// Fixit Smart Design System - Color Palette
/// Primary: Lime Yellow (#DBF262), Background: Dark Navy (#0A131F)
class AppColors {
  AppColors._();

  // Brand & Primary Colors — Lime Yellow
  static const Color primary = Color(0xFFDBF262);
  static const Color primaryLight = Color(0xFFEBFA8C);
  static const Color primaryDark = Color(0xFFB3C73B);

  // Dark theme primary
  static const Color primaryDarkTheme = Color(0xFFDBF262);

  // Secondary/Accent — Muted Seafoam
  static const Color secondary = Color(0xFF7AA5A7);
  static const Color secondaryLight = Color(0xFF98C2C4);
  static const Color secondaryDark = Color(0xFF5E8B8D);

  // Accent — Bright Royal Blue
  static const Color accent = Color(0xFF1B61EB);
  static const Color accentLight = Color(0xFF86B0FF);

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

  static const Color info = Color(0xFF1B61EB); // Royal Blue
  static const Color infoLight = Color(0xFF86B0FF);
  static const Color infoDark = Color(0xFF0F40A6);

  static const Color error = Color(0xFFF44336);
  static const Color errorLight = Color(0xFFE57373);
  static const Color errorDark = Color(0xFFD32F2F);

  // Backgrounds - Dark Navy (80% from image 1)
  static const Color backgroundLight = Color(0xFF0A131F); 
  static const Color backgroundDark = Color(0xFF0A131F);

  // Surfaces (70% from image 1)
  static const Color surfaceLight = Color(0xFF132235); 
  static const Color surfaceDark = Color(0xFF132235);

  // Glassmorphism & Tints
  static const Color glassBackground = Color(0x0DFFFFFF); // 5% white
  static const Color glassBorder = Color(0x14FFFFFF); // 8% white
  static const Color glassHighlight = Color(0x1AFFFFFF); // 10% white
  static const Color cardElevated = Color(0xFF1C2D42); 
  static const Color surfaceContainer = Color(0xFF17283C);

  // Text Colors (Soft Sky 0% is #F2FAFF)
  static const Color textPrimary = Color(0xFFF2FAFF);
  static const Color textSecondary = Color(0xFFB0C4DE); // 20% slate
  static const Color textTertiary = Color(0xFF637D94); // 50%
  static const Color textDisabled = Color(0xFF3D5266); // 60%

  // Grayscale Shades from Image 1
  static const Color gray80 = Color(0xFF0A131F);
  static const Color gray70 = Color(0xFF132235);
  static const Color gray60 = Color(0xFF3D5266);
  static const Color gray50 = Color(0xFF637D94);
  static const Color gray20 = Color(0xFFB0C4DE);
  static const Color gray10 = Color(0xFFE1E8F0);
  static const Color gray0 = Color(0xFFF2FAFF);

  // Border Colors
  static const Color borderLight = Color(0xFF263C52); // 60%
  static const Color borderDefault = Color(0xFF263C52);
  static const Color borderDark = Color(0xFF132235);
  static const Color borderActive = Color(0xFFDBF262); // Lime Yellow for active state

  // Divider Colors
  static const Color divider = Color(0xFF263C52);

  // Status Badge Colors (Using 15% opacities for backgrounds, 100% for text)
  static const Color statusCompletedBg = Color(0x264CAF50); // 15% Opacity
  static const Color statusCompletedText = Color(0xFF4CAF50);

  static const Color statusPendingBg = Color(0x00000000); // Transparent (outline style)
  static const Color statusPendingText = Color(0xFFFFC107);
  static const Color statusPendingBorder = Color(0xFFFFC107);

  static const Color statusInProgressBg = Color(0x26DBF262); // 15% Opacity Lime Yellow
  static const Color statusInProgressText = Color(0xFFDBF262);

  static const Color statusFailedBg = Color(0x26F44336); // 15% Opacity
  static const Color statusFailedText = Color(0xFFF44336);

  // Overlay Colors
  static const Color overlay = Color(0x800A131F);
  static const Color overlayDark = Color(0xB30A131F);

  // Shadow Colors (Using blue-gray shadows)
  static const Color shadow = Color(0x100A131F);
  static const Color shadowMedium = Color(0x200A131F);
  static const Color shadowStrong = Color(0x300A131F);

  // Input Field Colors
  static const Color inputBackground = Color(0xFF0C1826);
  static const Color inputBorder = Color(0xFF263C52);
  static const Color inputBorderFocused = primary;
  static const Color inputText = Color(0xFFF2FAFF);

  // Button Colors
  static const Color buttonPrimaryBg = primary;
  static const Color buttonPrimaryText = Color(0xFF0A131F); // Dark navy text on Lime Yellow primary button
  static const Color buttonSecondaryBg = Color(0x26DBF262); // 15% lime yellow
  static const Color buttonSecondaryText = Color(0xFFDBF262);

  // ============================================
  // DARK THEME COLORS (Mirrors Light because of strict dark aesthetic)
  // ============================================

  // Dark Theme Semantic Colors
  static const Color successDarkTheme = Color(0xFF4CAF50); 
  static const Color warningDarkTheme = Color(0xFFFFC107); 
  static const Color dangerDarkTheme = Color(0xFFF44336); 

  // Dark Theme Backgrounds
  static const Color backgroundDarkTheme = Color(0xFF0A131F);
  static const Color surfaceDarkTheme = Color(0xFF132235);
  static const Color surfaceVariantDark = Color(0xFF1C2D42);

  // Dark Theme Text Colors
  static const Color textPrimaryDark = Color(0xFFF2FAFF);
  static const Color textSecondaryDark = Color(0xFFB0C4DE);
  static const Color textTertiaryDark = Color(0xFF637D94);
  static const Color textDisabledDark = Color(0xFF3D5266);

  // Dark Theme Border Colors
  static const Color borderLightDark = Color(0xFF263C52);
  static const Color borderDefaultDark = Color(0xFF263C52);
  static const Color dividerDark = Color(0xFF263C52);

  // Dark Theme Status Badge Colors
  static const Color statusInProgressBgDark = Color(0x26DBF262);
  static const Color statusInProgressTextDark = Color(0xFFDBF262);
  static const Color statusInProgressBorderDark = Color(0x40DBF262);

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
  static const Color inputBackgroundDark = Color(0xFF0C1826);
  static const Color inputBorderDark = Color(0xFF263C52);
  static const Color inputBorderFocusedDark = secondary;
  static const Color inputTextDark = Color(0xFFF2FAFF);

  // Dark Theme Button Colors
  static const Color buttonPrimaryBgDark = primary; 
  static const Color buttonPrimaryTextDark = Color(0xFF0A131F);
  static const Color buttonSecondaryBgDark = Color(0x00000000);
  static const Color buttonSecondaryBorderDark = Color(0xFFDBF262);
  static const Color buttonSecondaryTextDark = Color(0xFFDBF262);

  // Dark Theme Overlay Colors
  static const Color overlayDarkTheme = Color(0x800A131F);
  static const Color scrimDark = Color(0xB30A131F);
}


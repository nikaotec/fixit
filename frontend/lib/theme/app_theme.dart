import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';
import 'app_typography.dart';

/// Fixit Smart Design System
/// Enforces a dark, premium aesthetic across both themes
class AppTheme {
  AppTheme._();

  /// "Light" Theme Configuration (We use the dark palette here too for consistency if they switch)
  static ThemeData get lightTheme {
    return _buildTheme(Brightness.light);
  }

  /// Dark Theme Configuration
  static ThemeData get darkTheme {
    return _buildTheme(Brightness.dark);
  }

  static ThemeData _buildTheme(Brightness brightness) {
    final baseTextTheme = TextTheme(
      displayLarge: AppTypography.headline1.copyWith(
        color: AppColors.textPrimary,
      ),
      displayMedium: AppTypography.headline2.copyWith(
        color: AppColors.textPrimary,
      ),
      displaySmall: AppTypography.headline3.copyWith(
        color: AppColors.textPrimary,
      ),
      headlineLarge: AppTypography.headline1.copyWith(
        color: AppColors.textPrimary,
      ),
      headlineMedium: AppTypography.headline2.copyWith(
        color: AppColors.textPrimary,
      ),
      headlineSmall: AppTypography.headline3.copyWith(
        color: AppColors.textPrimary,
      ),
      titleLarge: AppTypography.subtitle1.copyWith(
        color: AppColors.textPrimary,
      ),
      titleMedium: AppTypography.subtitle2.copyWith(
        color: AppColors.textPrimary,
      ),
      titleSmall: AppTypography.label.copyWith(color: AppColors.textPrimary),
      bodyLarge: AppTypography.bodyText.copyWith(
        color: AppColors.textSecondary,
      ),
      bodyMedium: AppTypography.bodyTextSmall.copyWith(
        color: AppColors.textSecondary,
      ),
      bodySmall: AppTypography.caption.copyWith(
        color: AppColors.textTertiary,
      ),
      labelLarge: AppTypography.button.copyWith(color: AppColors.textPrimary),
      labelMedium: AppTypography.buttonSmall.copyWith(
        color: AppColors.textPrimary,
      ),
      labelSmall: AppTypography.captionSmall.copyWith(
        color: AppColors.textTertiary,
      ),
    );

    // Both light and dark use the dark aesthetic, but we provide the correct Brightness enum
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark, // Enforce dark mode UI for the app

      // Color Scheme
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        onPrimary: Color(0xFF0A131F),
        primaryContainer: AppColors.primaryLight,
        onPrimaryContainer: Color(0xFF0A131F),

        secondary: AppColors.secondary,
        onSecondary: Colors.white,
        secondaryContainer: AppColors.secondaryLight,
        onSecondaryContainer: Colors.white,

        tertiary: AppColors.info,
        onTertiary: Colors.white,

        error: AppColors.danger,
        onError: Colors.white,
        errorContainer: AppColors.statusFailedBg,
        onErrorContainer: AppColors.statusFailedText,

        surface: AppColors.surfaceLight,
        onSurface: AppColors.textPrimary,
        surfaceContainerHighest: AppColors.backgroundLight,

        outline: AppColors.borderDefault,
        outlineVariant: AppColors.borderLight,

        shadow: AppColors.shadow,
        scrim: AppColors.overlayDark,
      ),

      // Scaffold Background
      scaffoldBackgroundColor: AppColors.backgroundLight,

      // App Bar Theme
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.headline2.copyWith(
          color: AppColors.textPrimary,
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary, size: 24),
        surfaceTintColor: Colors.transparent,
      ),

      // Text Theme using GoogleFonts Space Grotesk
      textTheme: GoogleFonts.spaceGroteskTextTheme(baseTextTheme),

      // Icon Theme
      iconTheme: const IconThemeData(color: AppColors.primary, size: 24),

      // Card Theme
      cardTheme: CardThemeData(
        color: AppColors.surfaceLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.glassBorder, width: 1),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),

      // Elevated Button Theme
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.buttonPrimaryBg,
          foregroundColor: AppColors.buttonPrimaryText,
          elevation: 4,
          shadowColor: AppColors.shadowMedium,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: AppTypography.button,
          minimumSize: const Size(88, 56),
        ),
      ),

      // Outlined Button Theme
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.buttonSecondaryText,
          backgroundColor: AppColors.buttonSecondaryBg,
          side: const BorderSide(color: AppColors.buttonSecondaryText, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: AppTypography.button,
          minimumSize: const Size(88, 56),
        ),
      ),

      // Text Button Theme
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: AppTypography.button,
        ),
      ),

      // Filled Button Theme (Secondary Button)
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.buttonSecondaryBg,
          foregroundColor: AppColors.buttonSecondaryText,
          elevation: 0,
          side: const BorderSide(
            color: AppColors.buttonSecondaryText,
            width: 1,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: AppTypography.button,
          minimumSize: const Size(88, 56),
        ),
      ),

      // Input Decoration Theme
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inputBackground,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),

        // Border styles
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.inputBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.inputBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.inputBorderFocused,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.danger, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderLight, width: 1),
        ),

        // Text styles
        labelStyle: AppTypography.label.copyWith(
          color: AppColors.textSecondary,
        ),
        floatingLabelStyle: AppTypography.label.copyWith(
          color: AppColors.primary,
        ),
        hintStyle: AppTypography.inputText.copyWith(
          color: AppColors.textTertiary,
        ),
        errorStyle: AppTypography.captionSmall.copyWith(
          color: AppColors.danger,
        ),

        // Icon theme
        iconColor: AppColors.textSecondary,
        prefixIconColor: AppColors.textSecondary,
        suffixIconColor: AppColors.primary,
      ),

      // Chip Theme
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceLight,
        deleteIconColor: AppColors.textSecondary,
        disabledColor: AppColors.backgroundLight,
        selectedColor: AppColors.primary,
        secondarySelectedColor: AppColors.primaryLight,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        labelStyle: AppTypography.badge.copyWith(color: AppColors.textPrimary),
        secondaryLabelStyle: AppTypography.badge.copyWith(color: AppColors.backgroundLight),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        side: const BorderSide(color: AppColors.borderLight, width: 1),
      ),

      // Divider Theme
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),

      // Bottom Navigation Bar Theme
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.surfaceLight,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textTertiary,
        selectedLabelStyle: AppTypography.captionSmall.copyWith(
          fontWeight: AppTypography.semiBold,
        ),
        unselectedLabelStyle: AppTypography.captionSmall,
        type: BottomNavigationBarType.fixed,
        elevation: 16,
      ),

      // Dialog Theme
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceLight,
        elevation: 24,
        shadowColor: AppColors.shadowMedium,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: AppColors.borderLight, width: 1)),
        titleTextStyle: AppTypography.headline3.copyWith(
          color: AppColors.textPrimary,
        ),
        contentTextStyle: AppTypography.bodyText.copyWith(
          color: AppColors.textSecondary,
        ),
      ),

      // Snackbar Theme
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceLight,
        contentTextStyle: AppTypography.bodyTextSmall.copyWith(
          color: AppColors.textPrimary,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: AppColors.primary, width: 1)),
        behavior: SnackBarBehavior.floating,
        elevation: 8,
      ),

      // Progress Indicator Theme
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.borderLight,
        circularTrackColor: AppColors.borderLight,
      ),

      // Switch Theme
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return AppColors.textTertiary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary.withValues(alpha: 0.3);
          }
          return AppColors.borderLight;
        }),
      ),

      // Checkbox Theme
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(AppColors.backgroundLight),
        side: const BorderSide(color: AppColors.borderDefault, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),

      // Radio Theme
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return AppColors.borderDefault;
        }),
      ),

      // Floating Action Button Theme
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: const Color(0xFF0D0D0D),
        elevation: 8,
        focusElevation: 10,
        hoverElevation: 10,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),

      // List Tile Theme
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        titleTextStyle: AppTypography.subtitle2.copyWith(
          color: AppColors.textPrimary,
        ),
        subtitleTextStyle: AppTypography.caption.copyWith(
          color: AppColors.textTertiary,
        ),
        leadingAndTrailingTextStyle: AppTypography.bodyTextSmall.copyWith(
          color: AppColors.textSecondary,
        ),
        iconColor: AppColors.primary,
        tileColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      // Badge Theme
      badgeTheme: const BadgeThemeData(
        backgroundColor: AppColors.danger,
        textColor: Colors.white,
        smallSize: 6,
        largeSize: 16,
      ),
    );
  }
}

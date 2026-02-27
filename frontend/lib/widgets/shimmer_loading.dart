import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../theme/app_colors.dart';

/// Generic shimmer placeholder for async loading states.
///
/// Usage:
/// ```dart
/// if (isLoading) ShimmerLoading.card() else MyWidget()
/// ```
class ShimmerLoading extends StatelessWidget {
  const ShimmerLoading({super.key, required this.child, this.isDark = false});

  final Widget child;
  final bool isDark;

  // ── Factory constructors ──────────────────────────────────────────────────

  /// Shimmer for a typical OS card (order card shaped placeholder).
  static Widget card({bool isDark = false}) => ShimmerLoading(
    isDark: isDark,
    child: Container(
      height: 100,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
    ),
  );

  /// Shimmer for a stats card row (3 cards).
  static Widget statsRow({bool isDark = false}) => ShimmerLoading(
    isDark: isDark,
    child: Row(
      children: List.generate(
        3,
        (_) => Expanded(
          child: Container(
            height: 90,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    ),
  );

  /// Shimmer for a checklist item.
  static Widget listItem({bool isDark = false}) => ShimmerLoading(
    isDark: isDark,
    child: Container(
      height: 56,
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  );

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final baseColor = isDark ? AppColors.surfaceDarkTheme : AppColors.slate200;
    final highlightColor = isDark
        ? AppColors.borderLightDark
        : AppColors.slate100;

    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      child: child,
    );
  }
}

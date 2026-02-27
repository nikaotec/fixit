import 'package:flutter/material.dart';

class NeumorphicContainer extends StatelessWidget {
  final Widget child;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final bool isDebossed;
  final Color? color;
  final VoidCallback? onTap;

  const NeumorphicContainer({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.borderRadius = 16.0,
    this.isDebossed = false,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Default background colors matching AppColors surface
    final baseColor = color ?? theme.colorScheme.surface;

    // Calculate shadow colors based on brightness
    final lightShadow = isDark ? const Color(0xFF1E293B) : Colors.white;
    final darkShadow = isDark
        ? const Color(0xFF020617)
        : const Color(0xFFD1D9E6);

    final container = Container(
      width: width,
      height: height,
      padding: padding ?? const EdgeInsets.all(16.0),
      margin: margin,
      decoration: BoxDecoration(
        color: baseColor,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: isDebossed
            ? [
                // In a true debossed setup, we would use inner shadows.
                // Flutter's built-in BoxShadow is outer-only.
                // We fake a simple debossed look by reversing shadow directions and using a slightly darker base if very faint,
                // or just outline borders. For a proper debossed we can use a border with gradients,
                // but a simple approach is keeping outer shadows very tight or reversing them.
                BoxShadow(
                  color: darkShadow,
                  offset: const Offset(-2, -2),
                  blurRadius: 4,
                ),
              ]
            : [
                BoxShadow(
                  color: darkShadow,
                  offset: const Offset(4, 4),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
                BoxShadow(
                  color: lightShadow,
                  offset: const Offset(-4, -4),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
      ),
      child: child,
    );

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: container);
    }

    return container;
  }
}

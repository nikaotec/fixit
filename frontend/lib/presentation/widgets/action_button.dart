import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A premium action button with orange gradient and animated chevrons.
/// Inspired by the Hume Smart Home "Configure" button style.
class ActionButton extends StatefulWidget {
  final String label;
  final IconData? leadingIcon;
  final VoidCallback onPressed;
  final bool isExpanded; // full width
  final bool showChevrons; // animated >>> on the right
  final Color? backgroundColor;

  const ActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.isExpanded = false,
    this.showChevrons = false,
    this.backgroundColor,
  });

  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton>
    with TickerProviderStateMixin {
  late AnimationController _pressController;
  late Animation<double> _scaleAnimation;
  late AnimationController _chevronController;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(parent: _pressController, curve: Curves.easeInOut),
    );

    _chevronController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    if (widget.showChevrons) {
      _chevronController.repeat();
    }
  }

  @override
  void didUpdateWidget(ActionButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showChevrons && !oldWidget.showChevrons) {
      _chevronController.repeat();
    } else if (!widget.showChevrons && oldWidget.showChevrons) {
      _chevronController.stop();
    }
  }

  @override
  void dispose() {
    _pressController.dispose();
    _chevronController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    _pressController.forward();
  }

  void _handleTapUp(TapUpDetails details) {
    _pressController.reverse();
    widget.onPressed();
  }

  void _handleTapCancel() {
    _pressController.reverse();
  }

  Widget _buildChevrons() {
    return AnimatedBuilder(
      animation: _chevronController,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            // Calculate a staggered opacity for each chevron
            final animationValue = _chevronController.value;
            // Shift the animation phase for each chevron (0, 0.33, 0.66)
            final phase = index * 0.33;
            // Create a wave effect (0 to 1 and back)
            final opacity = (math.sin((animationValue - phase) * math.pi * 2) + 1) / 2;

            return Padding(
              padding: const EdgeInsets.only(left: 2.0),
              child: Opacity(
                opacity: opacity.clamp(0.2, 1.0),
                child: const Icon(
                  Icons.chevron_right,
                  color: Color(0xFF0D0D0D),
                  size: 20,
                ),
              ),
            );
          }),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.backgroundColor ?? const Color(0xFFFF6D00);

    Widget content = Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        mainAxisSize: widget.isExpanded ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.leadingIcon != null) ...[
            Icon(widget.leadingIcon, color: const Color(0xFF0D0D0D)),
            const SizedBox(width: 8),
          ],
          Text(
            widget.label,
            style: const TextStyle(
              color: Color(0xFF0D0D0D),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (widget.showChevrons) ...[
            const SizedBox(width: 8),
            _buildChevrons(),
          ],
        ],
      ),
    );

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: content,
      ),
    );
  }
}

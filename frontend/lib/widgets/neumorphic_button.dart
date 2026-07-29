import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'neumorphic_container.dart';

class NeumorphicButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onPressed;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final bool isPrimary; // If true, use vibrant orange from theme
  final bool isSolid;
  final bool isDisabled;

  const NeumorphicButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.borderRadius = 16.0,
    this.padding,
    this.color,
    this.isPrimary = false,
    this.isSolid = false,
    this.isDisabled = false,
  });

  @override
  State<NeumorphicButton> createState() => _NeumorphicButtonState();
}

class _NeumorphicButtonState extends State<NeumorphicButton> {
  bool _isPressed = false;

  void _onPointerDown(PointerDownEvent event) {
    if (widget.isDisabled) return;
    HapticFeedback.heavyImpact();
    setState(() {
      _isPressed = true;
    });
  }

  void _onPointerUp(PointerUpEvent event) {
    if (widget.isDisabled) return;
    setState(() {
      _isPressed = false;
    });
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseColor = widget.isPrimary
        ? theme.colorScheme.primary
        : (widget.color ?? theme.colorScheme.surface);
    final buttonColor = widget.isDisabled
        ? baseColor.withValues(alpha: 0.5)
        : baseColor;

    final padding =
        widget.padding ??
        const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0);

    return Semantics(
      button: true,
      enabled: !widget.isDisabled,
      onTap: widget.isDisabled ? null : widget.onPressed,
      child: Opacity(
        opacity: widget.isDisabled ? 0.6 : 1.0,
        child: Listener(
          onPointerDown: _onPointerDown,
          onPointerUp: _onPointerUp,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            child: widget.isSolid
                ? Container(
                    constraints: const BoxConstraints(
                      minHeight: 56.0,
                      minWidth: 56.0,
                    ),
                    padding: padding,
                    decoration: BoxDecoration(
                      color: _isPressed
                          ? buttonColor.withValues(alpha: 0.8)
                          : buttonColor,
                      borderRadius: BorderRadius.circular(widget.borderRadius),
                      boxShadow: _isPressed
                          ? []
                          : [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                offset: const Offset(0, 4),
                                blurRadius: 8,
                              ),
                            ],
                    ),
                    child: DefaultTextStyle.merge(
                      style: TextStyle(
                        color: widget.isPrimary
                            ? Colors.white
                            : theme.colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                      child: Center(child: widget.child),
                    ),
                  )
                : Container(
                    constraints: const BoxConstraints(
                      minHeight: 56.0,
                      minWidth: 56.0,
                    ),
                    child: NeumorphicContainer(
                      borderRadius: widget.borderRadius,
                      padding: padding,
                      color: buttonColor,
                      isDebossed: _isPressed,
                      child: DefaultTextStyle.merge(
                        style: TextStyle(
                          color: widget.isPrimary
                              ? Colors.white
                              : theme.colorScheme.onSurface,
                          fontWeight: FontWeight.bold,
                        ),
                        child: Center(child: widget.child),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

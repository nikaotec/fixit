import 'package:flutter/material.dart';

/// A compact KPI metric card with icon, large value, and label.
/// Features a count-up animation when the widget first appears.
class KpiCard extends StatefulWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color? accentColor;
  final VoidCallback? onTap;

  const KpiCard({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.accentColor,
    this.onTap,
  });

  @override
  State<KpiCard> createState() => _KpiCardState();
}

class _KpiCardState extends State<KpiCard> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  double? _targetValue;

  @override
  void initState() {
    super.initState();
    _targetValue = double.tryParse(widget.value.replaceAll(RegExp(r'[^0-9.]'), ''));
    
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    if (_targetValue != null) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(KpiCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      final newTarget = double.tryParse(widget.value.replaceAll(RegExp(r'[^0-9.]'), ''));
      if (newTarget != _targetValue) {
        setState(() {
          _targetValue = newTarget;
        });
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor ?? const Color(0xFFFF6D00);

    Widget content = Container(
      decoration: BoxDecoration(
        color: const Color(0x0DFFFFFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0x14FFFFFF),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                widget.icon,
                color: accent,
                size: 18,
              ),
            ),
            const SizedBox(height: 4),
            _targetValue != null
                ? AnimatedBuilder(
                    animation: _animation,
                    builder: (context, child) {
                      final currentVal = _targetValue! * _animation.value;
                      final isInt = _targetValue! % 1 == 0;
                      final displayStr = isInt
                          ? currentVal.toInt().toString()
                          : currentVal.toStringAsFixed(1);

                      final match =
                          RegExp(r'[0-9.]+').firstMatch(widget.value);
                      String display = widget.value;
                      if (match != null) {
                        display = widget.value.replaceRange(
                            match.start, match.end, displayStr);
                      }

                      return Text(
                        display,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      );
                    },
                  )
                : Text(
                    widget.value,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
            const SizedBox(height: 2),
            Text(
              widget.label,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF9E9E9E),
              ),
            ),
          ],
        ),
      ),
    );

    if (widget.onTap != null) {
      return GestureDetector(
        onTap: widget.onTap,
        child: content,
      );
    }
    return content;
  }
}

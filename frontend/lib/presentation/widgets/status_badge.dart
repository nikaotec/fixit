import 'package:flutter/material.dart';

/// A pill-shaped status badge with semantic coloring.
/// Shows a colored dot + label text.
enum StatusType { pending, assigned, inProgress, completed, failed, cancelled }

class StatusBadge extends StatelessWidget {
  final StatusType status;
  final String? label; // if null, uses default label for status
  final double fontSize;

  const StatusBadge({
    super.key,
    required this.status,
    this.label,
    this.fontSize = 12.0,
  });

  Color _getStatusColor() {
    switch (status) {
      case StatusType.pending:
        return const Color(0xFFFFC107); // amber
      case StatusType.assigned:
        return const Color(0xFF2196F3); // blue
      case StatusType.inProgress:
        return const Color(0xFFFF6D00); // orange
      case StatusType.completed:
        return const Color(0xFF4CAF50); // green
      case StatusType.failed:
        return const Color(0xFFF44336); // red
      case StatusType.cancelled:
        return const Color(0xFF9E9E9E); // gray
    }
  }

  String _getDefaultLabel() {
    switch (status) {
      case StatusType.pending:
        return 'PENDING';
      case StatusType.assigned:
        return 'ATRIBUÍDA';
      case StatusType.inProgress:
        return 'IN PROGRESS';
      case StatusType.completed:
        return 'COMPLETED';
      case StatusType.failed:
        return 'FAILED';
      case StatusType.cancelled:
        return 'CANCELLED';
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getStatusColor();
    final displayText = label ?? _getDefaultLabel();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(
          color: color.withValues(alpha: 0.30),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            displayText.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Order status values used across the app.
enum OrderStatus { pending, inProgress, completed, overdue }

/// Standardized status badge following the Cobalt Enterprise Design System.
///
/// - Pendente  → Outline Amber (#FFBF00)
/// - Em Progresso → Solid Cobalt Blue (#0047AB)
/// - Concluído → Solid Green (#2ECC71)
/// - Atrasado  → Solid Red (#E74C3C)
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status, this.isDark = false});

  final OrderStatus status;
  final bool isDark;

  // ── Helpers ───────────────────────────────────────────────────────────────

  /// Converts a raw string status (e.g. from Firestore) to [OrderStatus].
  static OrderStatus fromString(String raw) {
    switch (raw.toUpperCase()) {
      case 'IN_PROGRESS':
      case 'EM PROGRESSO':
      case 'INPROGRESS':
        return OrderStatus.inProgress;
      case 'COMPLETED':
      case 'CONCLUÍDO':
      case 'CONCLUIDO':
        return OrderStatus.completed;
      case 'OVERDUE':
      case 'ATRASADO':
        return OrderStatus.overdue;
      default:
        return OrderStatus.pending;
    }
  }

  _BadgeStyle _resolveStyle() {
    switch (status) {
      case OrderStatus.pending:
        return _BadgeStyle(
          label: 'PENDENTE',
          textColor: AppColors.warning,
          bgColor: Colors.transparent,
          borderColor: AppColors.warning,
          isOutline: true,
        );
      case OrderStatus.inProgress:
        return _BadgeStyle(
          label: 'EM PROGRESSO',
          textColor: Colors.white,
          bgColor: isDark ? AppColors.primaryDarkTheme : AppColors.primary,
          borderColor: Colors.transparent,
          isOutline: false,
        );
      case OrderStatus.completed:
        return _BadgeStyle(
          label: 'CONCLUÍDO',
          textColor: Colors.white,
          bgColor: AppColors.success,
          borderColor: Colors.transparent,
          isOutline: false,
        );
      case OrderStatus.overdue:
        return _BadgeStyle(
          label: 'ATRASADO',
          textColor: Colors.white,
          bgColor: AppColors.danger,
          borderColor: Colors.transparent,
          isOutline: false,
        );
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final s = _resolveStyle();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: s.isOutline ? Colors.transparent : s.bgColor,
        borderRadius: BorderRadius.circular(6),
        border: s.isOutline
            ? Border.all(color: s.borderColor, width: 1.5)
            : null,
      ),
      child: Text(
        s.label,
        style: AppTypography.overline.copyWith(
          fontSize: 10,
          color: s.textColor,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          height: 1.2,
        ),
      ),
    );
  }
}

class _BadgeStyle {
  const _BadgeStyle({
    required this.label,
    required this.textColor,
    required this.bgColor,
    required this.borderColor,
    required this.isOutline,
  });

  final String label;
  final Color textColor;
  final Color bgColor;
  final Color borderColor;
  final bool isOutline;
}

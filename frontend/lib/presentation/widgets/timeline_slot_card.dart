import 'package:flutter/material.dart';
import '../../domain/entities/schedule_slot.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import 'glass_card.dart';

class TimelineSlotCard extends StatelessWidget {
  final ScheduleSlot slot;
  final VoidCallback? onTap;

  const TimelineSlotCard({
    super.key,
    required this.slot,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color indicatorColor;
    IconData icon;
    String statusText;

    switch (slot.type) {
      case ScheduleSlotType.free:
        indicatorColor = AppColors.success;
        icon = Icons.check_circle_outline;
        statusText = 'Livre';
        break;
      case ScheduleSlotType.lunch:
        indicatorColor = AppColors.warning;
        icon = Icons.restaurant_outlined;
        statusText = 'Horário de Almoço';
        break;
      case ScheduleSlotType.blocked:
        indicatorColor = AppColors.danger;
        icon = Icons.block;
        statusText = slot.blockReason ?? 'Bloqueado';
        break;
      case ScheduleSlotType.serviceOrder:
        indicatorColor = AppColors.primary;
        icon = Icons.assignment_outlined;
        statusText = 'Em Atendimento';
        break;
    }

    final startStr =
        '${slot.startTime.hour.toString().padLeft(2, '0')}:${slot.startTime.minute.toString().padLeft(2, '0')}';
    final endStr =
        '${slot.endTime.hour.toString().padLeft(2, '0')}:${slot.endTime.minute.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        borderRadius: 16,
        onTap: onTap,
        child: Row(
          children: [
            // Horário
            SizedBox(
              width: 50,
              child: Text(
                startStr,
                style: AppTypography.headline3.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),

            // Indicador de cor vertical
            Container(
              width: 4,
              height: 36,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: indicatorColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Ícone + Descrição
            Icon(icon, color: indicatorColor, size: 20),
            const SizedBox(width: 10),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    slot.label,
                    style: AppTypography.bodyText.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$startStr às $endStr • $statusText',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColors.slate400,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            if (slot.isFree)
              const Icon(Icons.add_circle_outline, color: AppColors.primary, size: 20),
            if (slot.isOccupied)
              const Icon(Icons.chevron_right, color: AppColors.slate400, size: 20),
          ],
        ),
      ),
    );
  }
}

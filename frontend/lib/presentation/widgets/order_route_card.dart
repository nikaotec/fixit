import 'package:flutter/material.dart';
import 'package:fixit/domain/domain.dart';
import 'package:fixit/theme/app_colors.dart';

class OrderRouteCard extends StatelessWidget {
  final OrderEntity order;
  final int index;
  final VoidCallback? onTap;
  final VoidCallback? onStart;

  const OrderRouteCard({
    super.key,
    required this.order,
    required this.index,
    this.onTap,
    this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    Icons.drag_handle,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.equipmentBrand ?? 'OS #${order.id.value.substring(0, 8)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
Text(
                        order.problemDescription!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textDisabled,
                          fontSize: 12,
                        ),
                      ),
                    Row(
                      children: [
                        Icon(
                          Icons.schedule,
                          size: 14,
                          color: AppColors.textTertiary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _getStatusLabel(order.status),
                          style: TextStyle(
                            color: _getStatusColor(order.status),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 12),
                          Icon(
                            Icons.build,
                            size: 14,
                            color: AppColors.textTertiary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            order.orderType.displayName,
                            style: TextStyle(
                              color: AppColors.textTertiary,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (order.status == OrderStatus.atribuida && onStart != null)
                TextButton(
                  onPressed: onStart,
                  child: const Text('Iniciar'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _getStatusLabel(OrderStatus status) {
    switch (status) {
      case OrderStatus.atribuida:
        return 'Atribuída';
      case OrderStatus.emAndamento:
        return 'Em Andamento';
      case OrderStatus.concluida:
        return 'Concluída';
      case OrderStatus.cancelada:
        return 'Cancelada';
      default:
        return status.displayName;
    }
  }

  Color _getStatusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.atribuida:
        return AppColors.primary;
      case OrderStatus.emAndamento:
        return AppColors.warning;
      case OrderStatus.concluida:
        return AppColors.success;
      case OrderStatus.cancelada:
        return AppColors.danger;
      default:
        return AppColors.textDisabled;
    }
  }
}

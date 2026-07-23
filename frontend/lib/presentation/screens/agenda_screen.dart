import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../../providers/user_provider.dart';
import '../providers/schedule_provider.dart';
import '../../domain/entities/schedule_slot.dart';
import '../../domain/entities/schedule_block.dart';
import '../../domain/entities/technician_availability.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../widgets/glass_card.dart';
import '../widgets/action_button.dart';
import '../widgets/timeline_slot_card.dart';

class AgendaScreen extends StatefulWidget {
  const AgendaScreen({super.key});

  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initData();
    });
  }

  void _initData() {
    final userProvider = context.read<UserProvider>();
    final userId = (userProvider.id != null && userProvider.id!.isNotEmpty)
        ? userProvider.id!
        : 'default_tech';
    context.read<ScheduleProvider>().loadSchedule(userId);
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final scheduleProvider = context.watch<ScheduleProvider>();
    final userId = (userProvider.id != null && userProvider.id!.isNotEmpty)
        ? userProvider.id!
        : 'default_tech';
    final isManager = userProvider.isAdmin;

    return Scaffold(
      backgroundColor: AppColors.backgroundDarkTheme,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Agenda & Disponibilidade'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: AppColors.primary),
            tooltip: 'Configurar Horários',
            onPressed: () {
              context.push('/agenda/config');
            },
          ),
          if (isManager)
            IconButton(
              icon: const Icon(Icons.analytics_outlined, color: AppColors.primary),
              tooltip: 'Monitoramento em Tempo Real',
              onPressed: () {
                context.push('/agenda/monitoring');
              },
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Seletor de datas da semana
            _buildDatePicker(scheduleProvider, userId),

            // Alerta de OSs aguardando aceite
            _buildPendingAcceptanceSection(scheduleProvider),

            // Timeline de slots do dia
            Expanded(
              child: scheduleProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _buildTimeline(scheduleProvider, userId),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDatePicker(ScheduleProvider provider, String userId) {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));

    return Container(
      height: 85,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: 7,
        itemBuilder: (context, index) {
          final date = startOfWeek.add(Duration(days: index));
          final isSelected =
              date.day == provider.selectedDate.day && date.month == provider.selectedDate.month;
          final isToday = date.day == now.day && date.month == now.month;

          return GestureDetector(
            onTap: () => provider.setSelectedDate(date, userId: userId),
            child: Container(
              width: 54,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : const Color(0x0DFFFFFF),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primary
                      : (isToday ? AppColors.primary : const Color(0x14FFFFFF)),
                  width: isToday ? 1.5 : 1.0,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateFormat('EEE', 'pt_BR').format(date).toUpperCase(),
                    style: TextStyle(
                      color: isSelected ? Colors.black : AppColors.slate400,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${date.day}',
                    style: TextStyle(
                      color: isSelected ? Colors.black : Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPendingAcceptanceSection(ScheduleProvider provider) {
    final pendingOrders = provider.assignedOrders
        .where((o) => o.status == 'AGUARDANDO_ACEITE')
        .toList();

    if (pendingOrders.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        borderRadius: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.notifications_active, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  'NOVA OS ATRIBUÍDA — REQUER SEU ACEITE',
                  style: AppTypography.captionSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...pendingOrders.map((order) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'OS #${order.id.length > 5 ? order.id.substring(order.id.length - 5).toUpperCase() : order.id} • ${order.equipamento.nome}',
                    style: AppTypography.bodyText.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Cliente: ${order.cliente?.nome ?? 'Não informado'}',
                    style: AppTypography.caption.copyWith(color: AppColors.slate400),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ActionButton(
                          label: 'Aceitar OS',
                          backgroundColor: AppColors.success,
                          onPressed: () => provider.acceptOrder(order.id),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextButton(
                          onPressed: () => _showRefuseDialog(context, provider, order.id),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            side: const BorderSide(color: AppColors.danger),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28)),
                          ),
                          child: const Text('Recusar',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeline(ScheduleProvider provider, String userId) {
    final slots = provider.dailySlots;

    if (slots.isEmpty) {
      return const Center(
        child: Text('Nenhum horário configurado.', style: TextStyle(color: AppColors.slate400)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: slots.length,
      itemBuilder: (context, index) {
        final slot = slots[index];
        return TimelineSlotCard(
          slot: slot,
          onTap: () {
            if (slot.type == ScheduleSlotType.serviceOrder && slot.orderId != null) {
              _showOrderStatusDialog(context, provider, slot.orderId!);
            } else if (slot.type == ScheduleSlotType.free) {
              _showFreeSlotActionsDialog(context, provider, slot, userId);
            } else if (slot.type == ScheduleSlotType.blocked) {
              _showBlockedSlotActionsDialog(context, provider, slot);
            } else if (slot.type == ScheduleSlotType.lunch) {
              _showLunchEditDialog(context, provider);
            }
          },
        );
      },
    );
  }

  /// Dialog para opções de slot LIVRE (Mudar para ocupado/bloqueado ou alterar almoço)
  void _showFreeSlotActionsDialog(
      BuildContext context, ScheduleProvider provider, ScheduleSlot slot, String userId) {
    final startStr =
        '${slot.startTime.hour.toString().padLeft(2, '0')}:${slot.startTime.minute.toString().padLeft(2, '0')}';
    final endStr =
        '${slot.endTime.hour.toString().padLeft(2, '0')}:${slot.endTime.minute.toString().padLeft(2, '0')}';

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceDarkTheme,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Horário Livre ($startStr às $endStr)',
                style: AppTypography.headline2.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 4),
              const Text('O que você deseja fazer com este horário?',
                  style: TextStyle(color: AppColors.slate400)),
              const SizedBox(height: 20),

              // Opção 1: Bloquear / Marcar como Ocupado
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _showBlockReasonPicker(context, provider, slot, userId);
                },
                icon: const Icon(Icons.block, color: Colors.white),
                label: const Text('Marcar como Ocupado / Bloquear',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
              const SizedBox(height: 10),

              // Opção 2: Definir Almoço neste horário
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _showLunchEditDialog(context, provider);
                },
                icon: const Icon(Icons.restaurant, color: AppColors.primary),
                label: const Text('Ajustar Horário do Almoço',
                    style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Modal para selecionar motivo e bloquear um horário livre específico
  void _showBlockReasonPicker(
      BuildContext context, ScheduleProvider provider, ScheduleSlot slot, String userId) {
    ScheduleBlockReason selectedReason = ScheduleBlockReason.indisponivel;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              backgroundColor: AppColors.surfaceDarkTheme,
              title: const Text('Bloquear Horário', style: TextStyle(color: Colors.white)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Selecione o motivo para marcar o horário das '
                    '${slot.startTime.hour}:00 às ${slot.endTime.hour}:00 como ocupado:',
                    style: const TextStyle(color: AppColors.slate400, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  DropdownButton<ScheduleBlockReason>(
                    value: selectedReason,
                    dropdownColor: AppColors.surfaceDarkTheme,
                    isExpanded: true,
                    style: const TextStyle(color: Colors.white),
                    items: ScheduleBlockReason.values.map((r) {
                      return DropdownMenuItem(value: r, child: Text(r.displayName));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setStateDialog(() => selectedReason = val);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar', style: TextStyle(color: AppColors.slate400)),
                ),
                TextButton(
                  onPressed: () {
                    final block = ScheduleBlock(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      userId: userId,
                      startDateTime: slot.startTime,
                      endDateTime: slot.endTime,
                      reason: selectedReason,
                    );
                    provider.addBlock(block);
                    Navigator.pop(context);
                  },
                  child: const Text('Confirmar Bloqueio', style: TextStyle(color: AppColors.primary)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Dialog para opções de slot BLOQUEADO (Liberar/Desbloquear horário)
  void _showBlockedSlotActionsDialog(
      BuildContext context, ScheduleProvider provider, ScheduleSlot slot) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceDarkTheme,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Horário Bloqueado: ${slot.label}',
                style: AppTypography.headline2.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 4),
              const Text('Deseja cancelar este bloqueio e tornar o horário livre?',
                  style: TextStyle(color: AppColors.slate400)),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () {
                  // Procura o bloqueio correspondente e remove
                  final matchingBlock = provider.blocks.firstWhere(
                    (b) =>
                        b.overlapsWith(slot.startTime) ||
                        b.overlapsWith(slot.endTime.subtract(const Duration(seconds: 1))),
                    orElse: () => ScheduleBlock(
                      id: '',
                      userId: '',
                      startDateTime: DateTime.now(),
                      endDateTime: DateTime.now(),
                      reason: ScheduleBlockReason.indisponivel,
                    ),
                  );

                  if (matchingBlock.id.isNotEmpty) {
                    provider.deleteBlock(matchingBlock.id);
                  }
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.check_circle_outline, color: Colors.white),
                label: const Text('Liberar Horário (Tornar Livre)',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Dialog para ajustar Horário de Almoço diretamente
  void _showLunchEditDialog(BuildContext context, ScheduleProvider provider) {
    final currentConfig = provider.availability;
    TimeOfDay newStart = currentConfig.lunchStart;
    TimeOfDay newEnd = currentConfig.lunchEnd;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceDarkTheme,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            final startStr =
                '${newStart.hour.toString().padLeft(2, '0')}:${newStart.minute.toString().padLeft(2, '0')}';
            final endStr =
                '${newEnd.hour.toString().padLeft(2, '0')}:${newEnd.minute.toString().padLeft(2, '0')}';

            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Ajustar Horário do Almoço',
                      style: AppTypography.headline2.copyWith(color: Colors.white)),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Início do Almoço:', style: TextStyle(color: Colors.white)),
                      GestureDetector(
                        onTap: () async {
                          final picked = await showTimePicker(context: context, initialTime: newStart);
                          if (picked != null) setStateModal(() => newStart = picked);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.primary),
                          ),
                          child: Text(startStr,
                              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Fim do Almoço:', style: TextStyle(color: Colors.white)),
                      GestureDetector(
                        onTap: () async {
                          final picked = await showTimePicker(context: context, initialTime: newEnd);
                          if (picked != null) setStateModal(() => newEnd = picked);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.primary),
                          ),
                          child: Text(endStr,
                              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      final updated = TechnicianAvailability(
                        userId: currentConfig.userId,
                        startTime: currentConfig.startTime,
                        endTime: currentConfig.endTime,
                        lunchStart: newStart,
                        lunchEnd: newEnd,
                        workDays: currentConfig.workDays,
                      );
                      provider.saveAvailability(updated);
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Text('Salvar Horário de Almoço',
                        style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showRefuseDialog(BuildContext context, ScheduleProvider provider, String orderId) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceDarkTheme,
        title: const Text('Recusar Atribuição', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Informe o motivo da recusa para notificar o gerente:',
              style: TextStyle(color: AppColors.slate400, fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'Ex: Fora da minha rota de hoje',
                hintStyle: TextStyle(color: AppColors.slate600),
                enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0x14FFFFFF))),
                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar', style: TextStyle(color: AppColors.slate400)),
          ),
          TextButton(
            onPressed: () {
              final reason = reasonController.text.trim();
              provider.refuseOrder(orderId, reason.isNotEmpty ? reason : 'Recusada pelo técnico');
              Navigator.pop(context);
            },
            child: const Text('Confirmar Recusa', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }

  void _showOrderStatusDialog(BuildContext context, ScheduleProvider provider, String orderId) {
    final order = provider.assignedOrders.firstWhere((o) => o.id == orderId);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceDarkTheme,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'OS #${order.id.length > 5 ? order.id.substring(order.id.length - 5).toUpperCase() : order.id}',
                style: AppTypography.headline2.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 4),
              Text(order.equipamento.nome, style: const TextStyle(color: AppColors.slate400)),
              const SizedBox(height: 16),
              const Text('STATUS OPERACIONAL',
                  style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 11)),
              const SizedBox(height: 12),
              _buildStatusButton(context, provider, orderId, 'EM_DESLOCAMENTO', 'Em Deslocamento', Icons.directions_car, AppColors.info),
              const SizedBox(height: 8),
              _buildStatusButton(context, provider, orderId, 'EM_ATENDIMENTO', 'Em Atendimento', Icons.build, AppColors.primary),
              const SizedBox(height: 8),
              _buildStatusButton(context, provider, orderId, 'CONCLUIDA', 'Concluir Serviço', Icons.check_circle, AppColors.success),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusButton(BuildContext context, ScheduleProvider provider, String orderId, String status, String label, IconData icon, Color color) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          provider.updateOrderStatus(orderId, status);
          Navigator.pop(context);
        },
        icon: Icon(icon, color: Colors.white),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}

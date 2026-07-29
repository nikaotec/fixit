import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/schedule_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../widgets/glass_card.dart';
import '../widgets/status_badge.dart';

class ManagerMonitoringScreen extends StatefulWidget {
  const ManagerMonitoringScreen({super.key});

  @override
  State<ManagerMonitoringScreen> createState() => _ManagerMonitoringScreenState();
}

class _ManagerMonitoringScreenState extends State<ManagerMonitoringScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ScheduleProvider>().startCompanyMonitoring();
    });
  }

  StatusType _parseStatus(String raw) {
    final s = raw.toUpperCase();
    if (s.contains('PENDENTE_ACEITACAO') || s == 'PENDENTE') return StatusType.pending;
    if (s.contains('RECUSA')) return StatusType.failed;
    if (s.contains('DESLOCAMENTO') || s.contains('ATENDIMENTO') || s.contains('EXECU') || s.contains('ANDAMENTO')) {
      return StatusType.inProgress;
    }
    if (s.contains('CONCLU') || s.contains('FINALIZ')) return StatusType.completed;
    return StatusType.pending;
  }

  String _statusLabel(String raw) {
    final status = raw.toUpperCase();
    if (status.contains('PENDENTE_ACEITACAO')) return 'Aguardando Aceite';
    if (status.contains('RECUSA')) return 'Recusada pelo Técnico';
    if (status.contains('EXECU')) return 'Em Execução';
    if (status.contains('ANDAMENTO') || status.contains('DESLOCAMENTO') || status.contains('ATENDIMENTO')) {
      return 'Em Andamento';
    }
    if (status.contains('CONCLU') || status.contains('FINALIZ')) {
      return 'Concluída';
    }
    return 'Pendente';
  }

  @override
  Widget build(BuildContext context) {
    final scheduleProvider = context.watch<ScheduleProvider>();
    final orders = scheduleProvider.companyOrders;

    return Scaffold(
      backgroundColor: AppColors.backgroundDarkTheme,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Painel de Monitoramento'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'ACOMPANHAMENTO EM TEMPO REAL',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Expanded(
                child: orders.isEmpty
                    ? const Center(
                        child: Text(
                          'Nenhuma OS atribuída no momento.',
                          style: TextStyle(color: AppColors.slate400),
                        ),
                      )
                    : ListView.builder(
                        itemCount: orders.length,
                        itemBuilder: (context, index) {
                          final order = orders[index];
                          final scheduledTimeStr = order.dataPrevista != null
                              ? DateFormat('dd/MM HH:mm').format(order.dataPrevista!)
                              : 'Sem data';

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: GlassCard(
                              padding: const EdgeInsets.all(14),
                              borderRadius: 18,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'OS #${order.id.length > 5 ? order.id.substring(order.id.length - 5).toUpperCase() : order.id}',
                                        style: AppTypography.bodyText.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      StatusBadge(
                                        status: _parseStatus(order.status),
                                        label: _statusLabel(order.status),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Técnico: ${order.responsavel?.name ?? 'Atribuído'}',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    'Cliente: ${order.cliente?.nome ?? 'Não informado'} • ${order.equipamento.nome}',
                                    style: const TextStyle(color: AppColors.slate400, fontSize: 13),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Agendado: $scheduledTimeStr',
                                        style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.bold),
                                      ),
                                      TextButton(
                                        onPressed: () {
                                          scheduleProvider.updateOrderStatus(order.id, 'AGUARDANDO_ATRIBUICAO');
                                        },
                                        style: TextButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          minimumSize: Size.zero,
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        child: const Text('Redistribuir', style: TextStyle(color: AppColors.danger, fontSize: 12)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

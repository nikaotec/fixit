import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/order.dart';
import '../presentation/widgets/voice_command_handler.dart';
import '../presentation/widgets/glass_card.dart';
import '../presentation/widgets/kpi_card.dart';
import '../presentation/widgets/action_button.dart';
import '../presentation/widgets/animated_list_item.dart';
import '../providers/user_provider.dart';
import '../services/firestore_order_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../services/global_voice_service.dart';
import 'execution_flow_screen.dart';
import 'inventory_screen.dart';
import 'order_details_screen.dart';
import 'qr_scanner_screen.dart';
import 'route_screen.dart';
import 'service_orders_screen.dart';

import '../services/firestore_notification_service.dart';

class TechnicianDashboardScreen extends StatefulWidget {
  const TechnicianDashboardScreen({super.key});

  @override
  State<TechnicianDashboardScreen> createState() =>
      _TechnicianDashboardScreenState();
}

class _TechnicianDashboardScreenState extends State<TechnicianDashboardScreen> {
  List<Order> _allOrders = [];
  bool _isLoading = true;
  StreamSubscription? _ordersSub;
  StreamSubscription? _voiceSub;

  @override
  void initState() {
    super.initState();
    _subscribeOrders();
    _subscribeVoiceCommands();
    FirestoreNotificationService.listenToUserNotifications();
  }

  @override
  void dispose() {
    _ordersSub?.cancel();
    _voiceSub?.cancel();
    super.dispose();
  }

  void _subscribeVoiceCommands() {
    _voiceSub?.cancel();
    _voiceSub = GlobalVoiceService().intentStream.listen((intent) {
      if (!mounted) return;
      if (intent is OpenOrderIntent) {
        final targetIndex = intent.orderIndex - 1;
        Order? orderToOpen;
        if (targetIndex >= 0 && targetIndex < _allOrders.length) {
          orderToOpen = _allOrders[targetIndex];
        } else {
          final targetStr = intent.orderIndex.toString();
          for (final o in _allOrders) {
            if (o.id == targetStr || o.id.contains(targetStr)) {
              orderToOpen = o;
              break;
            }
          }
        }

        if (orderToOpen != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OrderDetailsScreen(order: orderToOpen!),
            ),
          ).then((_) => _subscribeOrders());
        }
      }
    });
  }

  void _subscribeOrders() {
    _ordersSub?.cancel();
    _ordersSub = FirestoreOrderService.streamAll().listen(
      (orders) {
        if (!mounted) return;
        setState(() {
          _allOrders = orders;
          _isLoading = false;
        });
      },
      onError: (_) {
        if (!mounted) return;
        setState(() => _isLoading = false);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final userProvider = Provider.of<UserProvider>(context);
    final techName = userProvider.name ?? 'Técnico';
    final techId = userProvider.id;

    final techOrders = _allOrders.where((o) {
      if (techId == null) return true;
      return o.responsavel?.id == techId;
    }).toList();

    final pendingAcceptanceOrders = techOrders
        .where(
          (o) =>
              o.acceptanceStatus == 'PENDENTE' ||
              o.status.toUpperCase().contains('PENDENTE_ACEITACAO'),
        )
        .toList();

    final todayOrders = techOrders.isEmpty ? _allOrders : techOrders;
    final inProgressOrders = todayOrders
        .where((o) => o.status.toUpperCase().contains('ANDAMENTO'))
        .toList();
    final completedOrders = todayOrders
        .where(
          (o) =>
              o.status.toUpperCase().contains('CONCLU') ||
              o.status.toUpperCase().contains('FINALIZ'),
        )
        .toList();
    final pendingOrders = todayOrders
        .where(
          (o) =>
              !o.status.toUpperCase().contains('CONCLU') &&
              !o.status.toUpperCase().contains('FINALIZ') &&
              !o.status.toUpperCase().contains('ANDAMENTO') &&
              !o.status.toUpperCase().contains('PENDENTE_ACEITACAO'),
        )
        .toList();

    final activeOrder = inProgressOrders.isNotEmpty
        ? inProgressOrders.first
        : (pendingOrders.isNotEmpty ? pendingOrders.first : null);

    return VoiceCommandHandler(
      commands: {
        'scanner': () => _openScanner(),
        'escanear': () => _openScanner(),
        'rota': () => _openRoute(),
        'mapa': () => _openRoute(),
        'estoque': () => _openInventory(),
        'ordens': () => _openServiceOrders(),
      },
      child: Scaffold(
        backgroundColor: Colors.black, // True black background
        appBar: AppBar(
          title: Text(
            'Painel Técnico • FixIt',
            style: AppTypography.headline3.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: Colors.black,
          iconTheme: const IconThemeData(color: Colors.white),
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.qr_code_scanner, color: AppColors.primary),
              onPressed: _openScanner,
              tooltip: 'Escanear QR Code',
            ),
          ],
        ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : RefreshIndicator(
                onRefresh: () async => _subscribeOrders(),
                color: AppColors.primary,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (pendingAcceptanceOrders.isNotEmpty) ...[
                        AnimatedListItem(
                          index: 0,
                          child: _buildPendingAcceptanceSection(
                            pendingAcceptanceOrders,
                            techId,
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      AnimatedListItem(
                        index: 1,
                        child: _buildHeaderCard(techName),
                      ),
                      const SizedBox(height: 20),

                      AnimatedListItem(
                        index: 1,
                        child: Text(
                          'Métricas Diárias',
                          style: AppTypography.subtitle1.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      AnimatedListItem(
                        index: 2,
                        child: _buildKpiGrid(
                          total: todayOrders.length,
                          inProgress: inProgressOrders.length,
                          completed: completedOrders.length,
                          pending: pendingOrders.length,
                        ),
                      ),
                      const SizedBox(height: 24),

                      if (activeOrder != null) ...[
                        AnimatedListItem(
                          index: 3,
                          child: Text(
                            'Ordem de Serviço Prioritária',
                            style: AppTypography.subtitle1.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        AnimatedListItem(
                          index: 4,
                          child: _buildActiveOrderCard(activeOrder, l10n),
                        ),
                        const SizedBox(height: 24),
                      ],

                      AnimatedListItem(
                        index: 5,
                        child: Text(
                          'Ações Rápidas de Campo',
                          style: AppTypography.subtitle1.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      AnimatedListItem(index: 6, child: _buildQuickActions()),
                      const SizedBox(height: 24),

                      AnimatedListItem(
                        index: 7,
                        child: _buildPerformanceSection(
                          completedCount: completedOrders.length,
                        ),
                      ),
                      const SizedBox(height: 24), // bottom padding
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildHeaderCard(String name) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      borderRadius: 20,
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.15),
              border: Border.all(
                color: AppColors.primary,
                width: 2,
              ), // orange border avatar
            ),
            child: Center(
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : 'T',
                style: AppTypography.headline2.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Olá, $name',
                        style: AppTypography.subtitle1.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.verified,
                      color: AppColors.primary,
                      size: 18,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Em Operação / Disponível',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid({
    required int total,
    required int inProgress,
    required int completed,
    required int pending,
  }) {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.45,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        KpiCard(
          label: 'Total Atribuídas',
          value: total.toString(),
          icon: Icons.assignment_outlined,
          accentColor: AppColors.primary,
        ),
        KpiCard(
          label: 'Em Andamento',
          value: inProgress.toString(),
          icon: Icons.play_circle_outline,
          accentColor: AppColors.secondary,
        ),
        KpiCard(
          label: 'Concluídas',
          value: completed.toString(),
          icon: Icons.check_circle_outline,
          accentColor: AppColors.success,
        ),
        KpiCard(
          label: 'Pendentes',
          value: pending.toString(),
          icon: Icons.pending_actions,
          accentColor: AppColors.warning,
        ),
      ],
    );
  }

  Widget _buildActiveOrderCard(Order order, AppLocalizations l10n) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0x0DFFFFFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0x14FFFFFF),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 4,
                color: AppColors.primary,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.primary),
                            ),
                            child: Text(
                              'OS #${order.id.length > 5 ? order.id.substring(order.id.length - 5).toUpperCase() : order.id}',
                              style: AppTypography.captionSmall.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.secondary.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              order.status,
                              style: AppTypography.captionSmall.copyWith(
                                color: AppColors.secondary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        order.equipamento.nome,
                        style: AppTypography.bodyText.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        order.cliente?.nome ?? 'Cliente não informado',
                        style: AppTypography.caption.copyWith(color: Colors.white70),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ActionButton(
                              label: 'Iniciar Execução',
                              showChevrons: true,
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ExecutionFlowScreen(orderId: order.id),
                                  ),
                                ).then((_) => _subscribeOrders());
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            decoration: BoxDecoration(
                              color: const Color(0x0DFFFFFF),
                              borderRadius: BorderRadius.circular(28),
                            ),
                            child: IconButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => OrderDetailsScreen(order: order),
                                  ),
                                ).then((_) => _subscribeOrders());
                              },
                              icon: const Icon(
                                Icons.info_outline,
                                color: AppColors.primary,
                              ),
                              tooltip: 'Ver Detalhes',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        _buildActionTile(
          title: 'Escanear QR',
          icon: Icons.qr_code_scanner,
          color: AppColors.primary,
          onTap: _openScanner,
        ),
        const SizedBox(width: 10),
        _buildActionTile(
          title: 'Rotas GPS',
          icon: Icons.map_outlined,
          color: AppColors.success,
          onTap: _openRoute,
        ),
        const SizedBox(width: 10),
        _buildActionTile(
          title: 'Peças/Estoque',
          icon: Icons.inventory_2_outlined,
          color: AppColors.warning,
          onTap: _openInventory,
        ),
      ],
    );
  }

  Widget _buildActionTile({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        borderRadius: 14,
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypography.captionSmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceSection({required int completedCount}) {
    return GlassCard(
      padding: const EdgeInsets.all(18),
      borderRadius: 16,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.success.withValues(alpha: 0.15),
            ),
            child: const Icon(
              Icons.stars_rounded,
              color: AppColors.success,
              size: 32,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Desempenho de Campo',
                  style: AppTypography.bodyText.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$completedCount OS finalizadas com sucesso • Nível Técnico Avançado',
                  style: AppTypography.captionSmall.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openScanner() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const QRScannerScreen()),
    );
  }

  void _openRoute() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RouteScreen()),
    );
  }

  void _openInventory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const InventoryScreen()),
    );
  }

  void _openServiceOrders() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ServiceOrdersScreen()),
    );
  }

  Widget _buildPendingAcceptanceSection(List<Order> orders, String? techId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.notifications_active_outlined,
              color: AppColors.warning,
              size: 22,
            ),
            const SizedBox(width: 8),
            Text(
              'Novas Atribuições • Aguardando Aceite',
              style: AppTypography.subtitle1.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...orders.map((order) => _buildPendingAcceptanceCard(order, techId)),
      ],
    );
  }

  Widget _buildPendingAcceptanceCard(Order order, String? techId) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        borderRadius: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    'Nova OS #${order.id}',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColors.warning,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  order.equipamento.nome,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.slate400,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              order.problemDescription ?? order.orderType,
              style: AppTypography.bodyText.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.stars, color: AppColors.primary, size: 16),
                const SizedBox(width: 6),
                Text(
                  '+50 XP no aceite  •  -30 XP na recusa',
                  style: AppTypography.captionSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _handleDeclineOrder(order, techId),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'Recusar (-30 XP)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _handleAcceptOrder(order, techId),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'Aceitar (+50 XP)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleAcceptOrder(Order order, String? techId) async {
    if (techId == null) return;
    try {
      await FirestoreOrderService.acceptOrder(
        orderId: order.id,
        technicianId: techId,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Ordem aceita com sucesso! +50 XP adicionados ao seu perfil. 🎉',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao aceitar ordem: ${e.toString()}'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _handleDeclineOrder(Order order, String? techId) async {
    if (techId == null) return;
    final reasonController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppColors.surfaceDarkTheme,
            title: const Text(
              'Recusar Ordem de Serviço',
              style: TextStyle(color: Colors.white),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Atenção: Ao recusar a Ordem de Serviço, 30 XP serão deduzidos da sua pontuação de gamificação.',
                  style: TextStyle(color: AppColors.slate300, fontSize: 13),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: reasonController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Motivo da Recusa (opcional)',
                    labelStyle: TextStyle(color: AppColors.slate400),
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.danger,
                ),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Confirmar Recusa'),
              ),
            ],
          ),
    );

    if (confirmed == true && mounted) {
      try {
        await FirestoreOrderService.declineOrder(
          orderId: order.id,
          technicianId: techId,
          reason: reasonController.text.trim(),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ordem recusada. -30 XP aplicados.'),
              backgroundColor: AppColors.warning,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erro ao recusar ordem: ${e.toString()}'),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      }
    }
  }
}

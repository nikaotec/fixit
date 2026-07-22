import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/order.dart';
import '../presentation/widgets/voice_command_handler.dart';
import '../providers/user_provider.dart';
import '../services/firestore_order_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'execution_flow_screen.dart';
import 'inventory_screen.dart';
import 'order_details_screen.dart';
import 'qr_scanner_screen.dart';
import 'route_screen.dart';
import 'service_orders_screen.dart';

class TechnicianDashboardScreen extends StatefulWidget {
  const TechnicianDashboardScreen({super.key});

  @override
  State<TechnicianDashboardScreen> createState() =>
      _TechnicianDashboardScreenState();
}

class _TechnicianDashboardScreenState
    extends State<TechnicianDashboardScreen> {
  List<Order> _allOrders = [];
  bool _isLoading = true;
  StreamSubscription? _ordersSub;

  @override
  void initState() {
    super.initState();
    _subscribeOrders();
  }

  @override
  void dispose() {
    _ordersSub?.cancel();
    super.dispose();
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final userProvider = Provider.of<UserProvider>(context);
    final techName = userProvider.name ?? 'Técnico';
    final techId = userProvider.id;

    final techOrders = _allOrders.where((o) {
      if (techId == null) return true;
      return o.responsavel?.id == techId;
    }).toList();

    final todayOrders = techOrders.isEmpty ? _allOrders : techOrders;
    final inProgressOrders = todayOrders
        .where((o) => o.status.toUpperCase().contains('ANDAMENTO'))
        .toList();
    final completedOrders = todayOrders
        .where((o) =>
            o.status.toUpperCase().contains('CONCLU') ||
            o.status.toUpperCase().contains('FINALIZ'))
        .toList();
    final pendingOrders = todayOrders
        .where((o) =>
            !o.status.toUpperCase().contains('CONCLU') &&
            !o.status.toUpperCase().contains('FINALIZ') &&
            !o.status.toUpperCase().contains('ANDAMENTO'))
        .toList();

    final activeOrder = inProgressOrders.isNotEmpty
        ? inProgressOrders.first
        : (pendingOrders.isNotEmpty ? pendingOrders.first : null);

    final backgroundColor = isDark
        ? AppColors.backgroundDarkTheme
        : AppColors.backgroundLight;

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
        backgroundColor: backgroundColor,
        appBar: AppBar(
          title: Text(
            'Painel Técnico • FixIt',
            style: AppTypography.headline3.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: AppColors.surfaceDarkTheme,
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
                      _buildHeaderCard(techName, isDark),
                      const SizedBox(height: 20),

                      Text(
                        'Métricas Diárias',
                        style: AppTypography.subtitle1.copyWith(
                          color: isDark ? Colors.white : AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildKpiGrid(
                        total: todayOrders.length,
                        inProgress: inProgressOrders.length,
                        completed: completedOrders.length,
                        pending: pendingOrders.length,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 24),

                      if (activeOrder != null) ...[
                        Text(
                          'Ordem de Serviço Prioritária',
                          style: AppTypography.subtitle1.copyWith(
                            color: isDark ? Colors.white : AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildActiveOrderCard(activeOrder, isDark, l10n),
                        const SizedBox(height: 24),
                      ],

                      Text(
                        'Ações Rápidas de Campo',
                        style: AppTypography.subtitle1.copyWith(
                          color: isDark ? Colors.white : AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildQuickActions(isDark),
                      const SizedBox(height: 24),

                      _buildPerformanceSection(
                        completedCount: completedOrders.length,
                        isDark: isDark,
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildHeaderCard(String name, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF101F2B), Color(0xFF162A3B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.1),
            blurRadius: 16,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.15),
              border: Border.all(color: AppColors.primary, width: 2),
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
                    Text(
                      'Olá, $name',
                      style: AppTypography.subtitle1.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.verified, color: AppColors.primary, size: 18),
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
    required bool isDark,
  }) {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.6,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _buildKpiCard(
          title: 'Total Atribuídas',
          value: total.toString(),
          icon: Icons.assignment_outlined,
          color: AppColors.primary,
        ),
        _buildKpiCard(
          title: 'Em Andamento',
          value: inProgress.toString(),
          icon: Icons.play_circle_outline,
          color: AppColors.secondary,
        ),
        _buildKpiCard(
          title: 'Concluídas',
          value: completed.toString(),
          icon: Icons.check_circle_outline,
          color: AppColors.success,
        ),
        _buildKpiCard(
          title: 'Pendentes',
          value: pending.toString(),
          icon: Icons.pending_actions,
          color: AppColors.warning,
        ),
      ],
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceDarkTheme,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: AppTypography.captionSmall.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Icon(icon, color: color, size: 20),
            ],
          ),
          Text(
            value,
            style: AppTypography.headline1.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveOrderCard(Order order, bool isDark, AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDarkTheme,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.15),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),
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
            style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ExecutionFlowScreen(orderId: order.id),
                      ),
                    );
                  },
                  icon: const Icon(Icons.play_arrow, color: Colors.black),
                  label: const Text(
                    'Iniciar / Continuar OS',
                    style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OrderDetailsScreen(order: order),
                    ),
                  );
                },
                icon: const Icon(Icons.info_outline, color: AppColors.primary),
                tooltip: 'Ver Detalhes',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(bool isDark) {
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
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          decoration: BoxDecoration(
            color: AppColors.surfaceDarkTheme,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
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
      ),
    );
  }

  Widget _buildPerformanceSection({
    required int completedCount,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceDarkTheme,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.success.withValues(alpha: 0.15),
            ),
            child: const Icon(Icons.stars_rounded, color: AppColors.success, size: 32),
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
                    color: AppColors.textSecondary,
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
}

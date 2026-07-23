import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/order.dart';
import '../presentation/widgets/animated_list_item.dart';
import '../presentation/widgets/glass_card.dart';
import '../presentation/widgets/status_badge.dart';
import '../presentation/widgets/voice_command_handler.dart';
import '../providers/user_provider.dart';
import '../services/firestore_order_service.dart';
import '../services/global_voice_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/adaptive_scaffold.dart';
import 'create_service_order_screen.dart';
import 'order_details_screen.dart';

class ServiceOrdersScreen extends StatefulWidget {
  const ServiceOrdersScreen({super.key, this.isActive = false});

  final bool isActive;

  @override
  State<ServiceOrdersScreen> createState() => ServiceOrdersScreenState();
}

class ServiceOrdersScreenState extends State<ServiceOrdersScreen> {
  String _searchQuery = '';
  String _selectedFilter = 'all';
  bool _isLoading = false;
  String? _error;
  List<Order> _orders = [];
  StreamSubscription? _ordersSub;
  StreamSubscription? _voiceSub;
  Order? _selectedOrder;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _subscribeOrders();
    _voiceSub = GlobalVoiceService().intentStream.listen((intent) {
      if (!mounted || !widget.isActive) return;
      if (intent is OpenOrderIntent) {
        final currentFiltered = _filteredOrders();
        Order? orderToOpen;
        final index0 = intent.orderIndex - 1;

        if (index0 >= 0 && index0 < currentFiltered.length) {
          orderToOpen = currentFiltered[index0];
        } else if (index0 >= 0 && index0 < _orders.length) {
          orderToOpen = _orders[index0];
        } else {
          final targetStr = intent.orderIndex.toString();
          for (final o in _orders) {
            if (o.id == targetStr ||
                o.id.endsWith(targetStr) ||
                o.id.contains(targetStr)) {
              orderToOpen = o;
              break;
            }
          }
        }

        if (orderToOpen != null) {
          if (AdaptiveScaffold.isTablet(context)) {
            setState(() => _selectedOrder = orderToOpen);
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => OrderDetailsScreen(order: orderToOpen!),
              ),
            ).then((_) => _loadOrders());
          }
        }
      }
    });
  }

  void refreshOrders() {
    _loadOrders();
  }

  @override
  void dispose() {
    _ordersSub?.cancel();
    _voiceSub?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _subscribeOrders() {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    _ordersSub?.cancel();
    _ordersSub = FirestoreOrderService.streamAll().listen(
      (orders) {
        if (!mounted) return;
        setState(() {
          _orders = orders;
          _isLoading = false;
          _error = null;
        });
      },
      onError: (e) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _error = e.toString();
        });
      },
    );
  }

  Future<void> _loadOrders() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final list = await FirestoreOrderService.getAll();
      if (!mounted) return;
      setState(() {
        _orders = list;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final currentUserId = Provider.of<UserProvider>(context).id;
    final orders = _filteredOrders();
    final isTablet = AdaptiveScaffold.isTablet(context);

    final masterContent = VoiceCommandHandler(
      isActive: widget.isActive,
      scrollController: _scrollController,
      commands: {
        l10n.newOrder.toLowerCase(): () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateServiceOrderScreen()),
          ).then((result) {
            if (result == true) _loadOrders();
          });
        },
        l10n.filters.toLowerCase(): () {},
      },
      child: Scaffold(
        backgroundColor: Colors.black, // True black background
        appBar: AppBar(
          title: Text(
            l10n.ordersTitle,
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.black,
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.serviceOrdersTitle,
                    style: AppTypography.headline3.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              _buildSearchBar(l10n),
              _buildFilters(l10n),
              Expanded(child: _buildBody(orders, l10n, currentUserId)),
            ],
          ),
        ),
        floatingActionButton: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.4),
                blurRadius: 18,
                spreadRadius: 2,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: FloatingActionButton.extended(
            heroTag: 'service_orders_add_fab',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CreateServiceOrderScreen(),
                ),
              ).then((result) {
                if (result == true) _loadOrders();
              });
            },
            backgroundColor: AppColors.primary,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            icon: const Icon(
              Icons.add_rounded,
              color: Color(0xFF0D0D0D),
              size: 22,
            ),
            label: Text(
              l10n.newOrder,
              style: const TextStyle(
                color: Color(0xFF0D0D0D),
                fontWeight: FontWeight.bold,
                fontSize: 14,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ),
      ),
    );

    if (!isTablet) return masterContent;

    return AdaptiveScaffold(
      masterPane: masterContent,
      detailPane: _selectedOrder != null
          ? OrderDetailsScreen(order: _selectedOrder!)
          : null,
    );
  }

  List<Order> _filteredOrders() {
    final currentUserId = Provider.of<UserProvider>(context, listen: false).id;
    return _orders.where((order) {
      if (_selectedFilter == 'minhas') {
        if (order.responsavel?.id != currentUserId) return false;
      } else if (_selectedFilter != 'all') {
        final status = _statusKey(order.status);
        if (status != _selectedFilter) return false;
      }
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      final title = order.equipamento.nome.toLowerCase();
      final clientName = order.cliente?.nome.toLowerCase() ?? '';
      final code = order.equipamento.codigo.toLowerCase();
      return title.contains(q) || clientName.contains(q) || code.contains(q);
    }).toList();
  }

  Widget _buildBody(
    List<Order> orders,
    AppLocalizations l10n,
    String? currentUserId,
  ) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (_error != null) {
      return Center(
        child: Text(
          l10n.ordersLoadError,
          style: AppTypography.bodyText.copyWith(color: AppColors.slate300),
        ),
      );
    }
    if (orders.isEmpty) {
      return Center(
        child: Text(
          l10n.noOrdersFound,
          style: AppTypography.bodyText.copyWith(color: AppColors.slate300),
        ),
      );
    }
    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
      itemCount: orders.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final order = orders[index];
        return AnimatedListItem(
          index: index,
          child: _OrderCard(
            index: index + 1,
            order: order,
            roleLabel: _roleLabelForOrder(order, currentUserId, l10n),
            locationNotSpecified: l10n.locationNotSpecified,
            noScheduleLabel: l10n.noSchedule,
            onTap: () {
              if (AdaptiveScaffold.isTablet(context)) {
                setState(() => _selectedOrder = order);
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OrderDetailsScreen(order: order),
                  ),
                ).then((_) => _loadOrders());
              }
            },
          ),
        );
      },
    );
  }

  String? _roleLabelForOrder(
    Order order,
    String? currentUserId,
    AppLocalizations l10n,
  ) {
    if (currentUserId == null) return null;
    final isCreator = order.criador?.id == currentUserId;
    final isResponsible = order.responsavel?.id == currentUserId;
    if (isCreator && isResponsible) return l10n.roleCreatorResponsible;
    if (isCreator) return l10n.roleCreator;
    if (isResponsible) return l10n.roleResponsible;
    return null;
  }

  Widget _buildSearchBar(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: TextField(
        onChanged: (value) => setState(() => _searchQuery = value),
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: l10n.searchOrdersPlaceholder,
          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
          prefixIcon: const Icon(Icons.search, color: Colors.white54),
          filled: true,
          fillColor: const Color(0xFF1E1E1E), // Dark charcoal input
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF333333), width: 1),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF333333), width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary, width: 1),
          ),
        ),
      ),
    );
  }

  Widget _buildFilters(AppLocalizations l10n) {
    final chips = [
      _FilterItem(label: l10n.all, value: 'all'),
      _FilterItem(label: l10n.myOrders, value: 'minhas'),
      _FilterItem(label: l10n.statusPending, value: 'pending'),
      _FilterItem(label: l10n.statusInProgress, value: 'in_progress'),
      _FilterItem(label: l10n.statusOverdue, value: 'overdue'),
      _FilterItem(label: l10n.statusFinished, value: 'completed'),
    ];
    return SizedBox(
      height: 40,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemBuilder: (context, index) {
          final item = chips[index];
          final isActive = item.value == _selectedFilter;
          return GestureDetector(
            onTap: () => setState(() => _selectedFilter = item.value),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.primary.withValues(alpha: 0.2)
                    : const Color(0x0DFFFFFF),
                borderRadius: BorderRadius.circular(20), // pill-shape
                border: Border.all(
                  color: isActive ? AppColors.primary : const Color(0x1AFFFFFF),
                  width: 1,
                ),
              ),
              child: Text(
                item.label,
                style: TextStyle(
                  color: isActive ? AppColors.primary : Colors.white70,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ),
          );
        },
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemCount: chips.length,
      ),
    );
  }

  String _statusKey(String raw) {
    switch (raw.toUpperCase()) {
      case 'EM_EXECUCAO':
      case 'EM_EXECUÇÃO':
      case 'EM EXECUÇÃO':
      case 'EM EXECUCAO':
      case 'EM_ANDAMENTO':
      case 'EM ANDAMENTO':
        return 'in_progress';
      case 'FINALIZADA':
      case 'CONCLUIDA':
      case 'CONCLUÍDA':
        return 'completed';
      case 'ATRASADA':
        return 'overdue';
      case 'CANCELADA':
        return 'cancelled';
      default:
        return 'pending';
    }
  }
}

class _FilterItem {
  final String label;
  final String value;
  _FilterItem({required this.label, required this.value});
}

class _OrderCard extends StatelessWidget {
  final int index;
  final Order order;
  final VoidCallback onTap;
  final String? roleLabel;
  final String locationNotSpecified;
  final String noScheduleLabel;

  const _OrderCard({
    required this.index,
    required this.order,
    required this.onTap,
    this.roleLabel,
    required this.locationNotSpecified,
    required this.noScheduleLabel,
  });

  StatusType _parseStatus(String raw) {
    final status = raw.toUpperCase();
    if (status.contains('ANDAMENTO') || status.contains('EXECU')) return StatusType.inProgress;
    if (status.contains('CONCLU') || status.contains('FINALIZ')) {
      return StatusType.completed;
    }
    if (status.contains('ATRAS') || status.contains('FALHA')) {
      return StatusType.failed;
    }
    if (status.contains('CANCEL')) return StatusType.cancelled;
    return StatusType.pending;
  }

  String _statusLabel(String raw, BuildContext context) {
    final status = raw.toUpperCase();
    final l10n = AppLocalizations.of(context)!;
    if (status.contains('EXECU')) {
      return 'Em Execução';
    }
    if (status.contains('ANDAMENTO')) {
      return l10n.statusInProgress;
    }
    if (status.contains('CONCLU') || status.contains('FINALIZ')) {
      return l10n.statusFinished;
    }
    if (status.contains('ATRAS') || status.contains('FALHA')) {
      return l10n.statusOverdue;
    }
    if (status.contains('CANCEL')) {
      return l10n.statusCancelled;
    }
    return l10n.statusPending;
  }

  @override
  Widget build(BuildContext context) {
    final location = _buildLocation(order);
    final dueIn = _formatDue(order.dataPrevista, context);

    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: Text(
                  '#$index',
                  style: AppTypography.subtitle2.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.equipamento.nome,
                      style: AppTypography.bodyText.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'OS #${order.id.length > 5 ? order.id.substring(order.id.length - 5).toUpperCase() : order.id.toUpperCase()}',
                      style: AppTypography.caption.copyWith(
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                status: _parseStatus(order.status),
                label: _statusLabel(order.status, context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (order.cliente != null) ...[
            Row(
              children: [
                const Icon(
                  Icons.person_outline,
                  size: 16,
                  color: Colors.white54,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    order.cliente!.nome,
                    style: AppTypography.caption.copyWith(
                      color: Colors.white70,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
          ],
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: Colors.white54,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  location,
                  style: AppTypography.caption.copyWith(color: Colors.white70),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  if (roleLabel != null) _buildPill(roleLabel!),
                  _buildPill(order.priority),
                ],
              ),
              Row(
                children: [
                  const Icon(
                    Icons.access_time,
                    size: 14,
                    color: Colors.white54,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    dueIn,
                    style: AppTypography.captionSmall.copyWith(
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF2C2C2E),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: AppTypography.captionSmall.copyWith(
          color: Colors.white70,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  String _buildLocation(Order order) {
    final equipmentLocation = order.equipamento.localizacao;
    if (equipmentLocation != null && equipmentLocation.isNotEmpty) {
      return equipmentLocation;
    }
    final client = order.cliente;
    if (client == null) return locationNotSpecified;
    final parts = [
      if (client.rua != null) client.rua,
      if (client.numero != null) client.numero,
      if (client.bairro != null) client.bairro,
      if (client.cidade != null) client.cidade,
    ].where((e) => e != null && e.isNotEmpty).map((e) => e!).toList();
    if (parts.isEmpty) return locationNotSpecified;
    return parts.join(' • ');
  }

  String _formatDue(DateTime? due, BuildContext context) {
    if (due == null) return noScheduleLabel;
    final now = DateTime.now();
    final diff = due.difference(now);
    final l10n = AppLocalizations.of(context)!;
    if (diff.inMinutes < 0) return l10n.statusOverdue;
    if (diff.inHours < 1) return l10n.minutesAgo(diff.inMinutes);
    if (diff.inDays < 1) return l10n.hoursAgo(diff.inHours);
    return l10n.daysAgo(diff.inDays);
  }
}

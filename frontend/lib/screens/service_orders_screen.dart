import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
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
        final status = _statusKey(order);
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isTablet = width >= 600;
        final crossAxisCount = isTablet ? 2 : 1;

        Widget buildCard(Order order, int index) {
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
        }

        if (crossAxisCount > 1) {
          return GridView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: 220,
            ),
            itemCount: orders.length,
            itemBuilder: (context, index) => buildCard(orders[index], index),
          );
        }

        return ListView.separated(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
          itemCount: orders.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) => buildCard(orders[index], index),
        );
      },
    );
  }

  String? _roleLabelForOrder(
    Order order,
    String? currentUserId,
    AppLocalizations l10n,
  ) {
    final creatorName = _resolveCreatorName(order, currentUserId);
    final isCreator = currentUserId != null && order.criador?.id == currentUserId;
    final isResponsible = currentUserId != null && order.responsavel?.id == currentUserId;

    if (creatorName != null && creatorName.isNotEmpty) {
      if (isCreator && isResponsible) {
        return 'Criador: $creatorName (Resp.)';
      }
      return 'Criador: $creatorName';
    }

    if (currentUserId == null) return null;
    if (isCreator && isResponsible) return l10n.roleCreatorResponsible;
    if (isCreator) return l10n.roleCreator;
    if (isResponsible) return l10n.roleResponsible;
    return null;
  }

  String? _resolveCreatorName(Order order, String? currentUserId) {
    if (order.criador?.name != null && order.criador!.name.trim().isNotEmpty) {
      return order.criador!.name.trim();
    }
    if (currentUserId != null && order.criador?.id == currentUserId) {
      final user = FirebaseAuth.instance.currentUser;
      if (user?.displayName?.isNotEmpty == true) return user!.displayName!.trim();
      if (user?.email?.isNotEmpty == true) return user!.email!.split('@').first;
    }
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

  String _statusKey(Order order) {
    final raw = order.status.toUpperCase();
    final acc = order.acceptanceStatus?.toUpperCase();
    switch (raw) {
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
      case 'ATRIBUIDA':
        return acc == 'ACEITO' ? 'in_progress' : 'pending';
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

  StatusType _parseStatus(Order order) {
    final status = order.status.toUpperCase();
    final acc = order.acceptanceStatus?.toUpperCase();
    if (status.contains('ANDAMENTO') || status.contains('EXECU') || status.contains('PROGRESS')) {
      return StatusType.inProgress;
    }
    if (status.contains('CONCLU') || status.contains('FINALIZ') || status.contains('COMPLET') || status.contains('FINISH')) {
      return StatusType.completed;
    }
    if (status.contains('ATRAS') || status.contains('FALHA') || status.contains('FAIL')) {
      return StatusType.failed;
    }
    if (status.contains('CANCEL') || status.contains('RECUS')) return StatusType.cancelled;
    if (status == 'ATRIBUIDA' || acc == 'ACEITO') return StatusType.assigned;
    return StatusType.pending;
  }

  String _statusLabel(Order order, BuildContext context) {
    final status = order.status.toUpperCase();
    final acc = order.acceptanceStatus?.toUpperCase();
    final l10n = AppLocalizations.of(context)!;
    if (status.contains('EXECU') || status.contains('ANDAMENTO') || status.contains('PROGRESS')) {
      return l10n.statusInProgress;
    }
    if (status.contains('CONCLU') || status.contains('FINALIZ') || status.contains('COMPLET') || status.contains('FINISH')) {
      return l10n.statusFinished;
    }
    if (status.contains('ATRAS') || status.contains('FALHA') || status.contains('FAIL')) {
      return l10n.statusOverdue;
    }
    if (status.contains('CANCEL') || status.contains('RECUS')) {
      return l10n.statusCancelled;
    }
    if (acc == 'ACEITO' || (status == 'ATRIBUIDA' && acc != 'PENDENTE')) {
      return 'ATRIBUÍDA (ACEITA)';
    }
    if (status == 'PENDENTE_ACEITACAO' || acc == 'PENDENTE') {
      return 'PENDENTE ACEITE';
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
                      style: AppTypography.subtitle1.copyWith(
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
                status: _parseStatus(order),
                label: _statusLabel(order, context),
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
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (roleLabel != null) _buildPill(roleLabel!),
                    _buildPill(order.priority),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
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
      constraints: const BoxConstraints(maxWidth: 160),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF2C2C2E),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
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

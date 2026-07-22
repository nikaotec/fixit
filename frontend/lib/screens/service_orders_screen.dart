import 'dart:async';

import 'package:flutter/material.dart';
import 'qr_scanner_screen.dart';
import 'create_service_order_screen.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../l10n/app_localizations.dart';
import '../widgets/neumorphic_container.dart';
import '../widgets/neumorphic_input.dart';
import '../models/order.dart';
import '../providers/user_provider.dart';
import '../services/firestore_order_service.dart';
import '../services/global_voice_service.dart';
import '../presentation/widgets/voice_command_handler.dart';
import 'order_details_screen.dart';
import '../widgets/adaptive_scaffold.dart';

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
        final index0 = intent.orderIndex - 1; // 1-based to 0-based index

        if (index0 >= 0 && index0 < currentFiltered.length) {
          orderToOpen = currentFiltered[index0];
        } else if (index0 >= 0 && index0 < _orders.length) {
          orderToOpen = _orders[index0];
        } else {
          final targetStr = intent.orderIndex.toString();
          for (final o in _orders) {
            if (o.id == targetStr || o.id.endsWith(targetStr) || o.id.contains(targetStr)) {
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final currentUserId = Provider.of<UserProvider>(context).id;
    final background = isDark
        ? AppColors.backgroundDarkTheme
        : AppColors.backgroundLight;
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
        l10n.filters.toLowerCase(): () {
          // filters handled directly in UI

        },
      },
      child: Scaffold(
        backgroundColor: background,
      appBar: AppBar(title: Text(l10n.ordersTitle)),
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
                    color: isDark ? Colors.white : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            _buildSearchBar(isDark, l10n),
            _buildFilters(isDark, l10n),
            Expanded(child: _buildBody(orders, isDark, l10n, currentUserId)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateServiceOrderScreen()),
          ).then((result) {
            if (result == true) _loadOrders();
          });
        },
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.qr_code_scanner, color: Colors.white),
      ),
    ));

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
    bool isDark,
    AppLocalizations l10n,
    String? currentUserId,
  ) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Text(
          l10n.ordersLoadError,
          style: AppTypography.bodyText.copyWith(
            color: isDark ? AppColors.slate300 : AppColors.slate600,
          ),
        ),
      );
    }
    if (orders.isEmpty) {
      return Center(
        child: Text(
          l10n.noOrdersFound,
          style: AppTypography.bodyText.copyWith(
            color: isDark ? AppColors.slate300 : AppColors.slate600,
          ),
        ),
      );
    }
    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final order = orders[index];
        return _OrderCard(
          index: index + 1,
          order: order,
          statusColor: _statusColor(order.status, isDark),
          roleLabel: _roleLabelForOrder(order, currentUserId, l10n),
          statusLabel: _statusLabel(order.status, l10n),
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
              );
            }
          },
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

  Widget _buildSearchBar(bool isDark, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: NeumorphicInput(
        onChanged: (value) => setState(() => _searchQuery = value),
        prefixIcon: Icons.search,
        hintText: l10n.searchOrdersPlaceholder,
      ),
    );
  }

  Widget _buildFilters(bool isDark, AppLocalizations l10n) {
    final chips = [
      _FilterItem(label: l10n.all, value: 'all'),
      _FilterItem(label: l10n.myOrders, value: 'minhas'),
      _FilterItem(label: l10n.statusPending, value: 'pending'),
      _FilterItem(label: l10n.statusInProgress, value: 'in_progress'),
      _FilterItem(label: l10n.statusOverdue, value: 'overdue'),
      _FilterItem(label: l10n.statusFinished, value: 'completed'),
    ];
    return SizedBox(
      height: 44,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemBuilder: (context, index) {
          final item = chips[index];
          final isActive = item.value == _selectedFilter;
          final statusColor = _filterColor(item.value, isDark);
          return ChoiceChip(
            label: Text(item.label),
            selected: isActive,
            selectedColor: statusColor.withOpacity(0.15),
            labelStyle: TextStyle(
              color: isActive
                  ? statusColor
                  : statusColor.withOpacity(isDark ? 0.7 : 0.9),
              fontWeight: FontWeight.w600,
            ),
            onSelected: (_) => setState(() => _selectedFilter = item.value),
            backgroundColor: isDark ? AppColors.slate800 : AppColors.slate100,
          );
        },
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemCount: chips.length,
      ),
    );
  }

  Color _filterColor(String value, bool isDark) {
    switch (value) {
      case 'completed':
        return isDark
            ? AppColors.statusCompletedTextDark
            : AppColors.statusCompletedText;
      case 'overdue':
        return isDark
            ? AppColors.statusFailedTextDark
            : AppColors.statusFailedText;
      case 'in_progress':
        return isDark
            ? AppColors.statusInProgressTextDark
            : AppColors.statusInProgressText;
      case 'pending':
        return isDark
            ? AppColors.statusPendingTextDark
            : AppColors.statusPendingText;
      default:
        return isDark ? Colors.white : AppColors.textPrimary;
    }
  }

  String _statusKey(String raw) {
    switch (raw) {
      case 'EM_ANDAMENTO':
        return 'in_progress';
      case 'FINALIZADA':
        return 'completed';
      case 'ATRASADA':
        return 'overdue';
      case 'CANCELADA':
        return 'cancelled';
      default:
        return 'pending';
    }
  }

  String _statusLabel(String raw, AppLocalizations l10n) {
    switch (_statusKey(raw)) {
      case 'in_progress':
        return l10n.statusInProgress;
      case 'completed':
        return l10n.statusFinished;
      case 'overdue':
        return l10n.statusOverdue;
      case 'cancelled':
        return l10n.statusCancelled;
      default:
        return l10n.statusPending;
    }
  }

  Color _statusColor(String raw, bool isDark) {
    switch (raw) {
      case 'FINALIZADA':
        return isDark
            ? AppColors.statusCompletedTextDark
            : AppColors.statusCompletedText;
      case 'ATRASADA':
      case 'CANCELADA':
        return isDark
            ? AppColors.statusFailedTextDark
            : AppColors.statusFailedText;
      case 'EM_ANDAMENTO':
        return isDark
            ? AppColors.statusInProgressTextDark
            : AppColors.statusInProgressText;
      default:
        return isDark
            ? AppColors.statusPendingTextDark
            : AppColors.statusPendingText;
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
  final Color statusColor;
  final String? roleLabel;
  final String statusLabel;
  final String locationNotSpecified;
  final String noScheduleLabel;

  const _OrderCard({
    required this.index,
    required this.order,
    required this.onTap,
    required this.statusColor,
    this.roleLabel,
    required this.statusLabel,
    required this.locationNotSpecified,
    required this.noScheduleLabel,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final status = statusLabel;
    final location = _buildLocation(order);
    final dueIn = _formatDue(order.dataPrevista, context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: NeumorphicContainer(
        padding: const EdgeInsets.all(16),
        color: isDark ? AppColors.surfaceDarkTheme : AppColors.surfaceLight,
        borderRadius: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Order position badge for voice activation
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.primary.withOpacity(0.6), width: 1.5),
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
                        '${AppLocalizations.of(context)!.orderNumberLabel(index.toString())} • OS #${order.id.length > 5 ? order.id.substring(order.id.length - 5).toUpperCase() : order.id.toUpperCase()}',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        order.equipamento.nome,
                        style: AppTypography.bodyText.copyWith(
                          color: isDark ? Colors.white : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                _StatusChip(status: status),
              ],
            ),
            if (order.equipamento.nome.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.precision_manufacturing_outlined,
                    size: 14,
                    color: isDark ? AppColors.slate300 : AppColors.slate600,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      order.equipamento.nome,
                      style: AppTypography.caption.copyWith(
                        color: isDark ? AppColors.slate300 : AppColors.slate600,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Text(
              location,
              style: AppTypography.caption.copyWith(
                color: isDark ? AppColors.slate300 : AppColors.slate600,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (roleLabel != null) _roleChip(roleLabel!, isDark),
                      _chip(order.priority, isDark),
                      _chip('ID #${order.id}', isDark),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  dueIn,
                  style: AppTypography.captionSmall.copyWith(
                    color: isDark ? AppColors.slate300 : AppColors.slate600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _roleChip(String label, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate800 : AppColors.slate100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: AppTypography.captionSmall.copyWith(
          color: isDark ? AppColors.slate200 : AppColors.slate700,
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
    if (diff.inMinutes < 0) return statusLabel;
    if (diff.inHours < 1) return l10n.minutesAgo(diff.inMinutes);
    if (diff.inDays < 1) return l10n.hoursAgo(diff.inHours);
    return l10n.daysAgo(diff.inDays);
  }

  Widget _chip(String label, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate800 : AppColors.slate100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: AppTypography.captionSmall.copyWith(
          color: isDark ? AppColors.slate200 : AppColors.slate600,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Color bg;
    Color text;
    Color? border;
    IconData icon;
    final normalized = status.toLowerCase();
    if (normalized.contains('atras') || normalized.contains('cancel')) {
      bg = isDark ? AppColors.statusFailedBgDark : AppColors.statusFailedBg;
      text = isDark
          ? AppColors.statusFailedTextDark
          : AppColors.statusFailedText;
      border = isDark ? AppColors.statusFailedBorderDark : null;
      icon = Icons.warning_amber_rounded;
    } else if (normalized.contains('andamento')) {
      bg = isDark
          ? AppColors.statusInProgressBgDark
          : AppColors.statusInProgressBg;
      text = isDark
          ? AppColors.statusInProgressTextDark
          : AppColors.statusInProgressText;
      border = isDark ? AppColors.statusInProgressBorderDark : null;
      icon = Icons.settings;
    } else if (normalized.contains('conclu') ||
        normalized.contains('finaliz')) {
      bg = isDark
          ? AppColors.statusCompletedBgDark
          : AppColors.statusCompletedBg;
      text = isDark
          ? AppColors.statusCompletedTextDark
          : AppColors.statusCompletedText;
      border = isDark ? AppColors.statusCompletedBorderDark : null;
      icon = Icons.check_circle_outline;
    } else {
      bg = isDark ? AppColors.statusPendingBgDark : AppColors.statusPendingBg;
      text = isDark
          ? AppColors.statusPendingTextDark
          : AppColors.statusPendingText;
      border = AppColors.statusPendingBorder;
      icon = Icons.schedule;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: border != null ? Border.all(color: border, width: 1.5) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: text),
          const SizedBox(width: 4),
          Text(
            status,
            style: AppTypography.captionSmall.copyWith(
              color: text,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

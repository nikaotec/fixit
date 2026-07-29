import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/route_provider.dart';
import '../widgets/route_map_widget.dart';
import '../widgets/order_route_card.dart';
import '../theme/app_colors.dart';

class RouteScreen extends StatelessWidget {
  const RouteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    try {
      Provider.of<RouteProvider>(context, listen: false);
      return const _RouteScreenBody();
    } catch (_) {
      return ChangeNotifierProvider(
        create: (_) => RouteProvider(),
        child: const _RouteScreenBody(),
      );
    }
  }
}

class _RouteScreenBody extends StatefulWidget {
  const _RouteScreenBody();

  @override
  State<_RouteScreenBody> createState() => _RouteScreenBodyState();
}

class _RouteScreenBodyState extends State<_RouteScreenBody> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    try {
      final provider = context.read<RouteProvider>();
      await provider.loadAssignedOrders();
      if (mounted && provider.orders.isNotEmpty) {
        await provider.calculateRoute();
      }
    } catch (e) {
      debugPrint('RouteProvider error in _loadData: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDarkTheme,
      appBar: AppBar(
        title: const Text('Minha Rota'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: Consumer<RouteProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: AppColors.danger),
                  const SizedBox(height: 16),
                  Text(
                    provider.error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.danger),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadData,
                    child: const Text('Tentar novamente'),
                  ),
                ],
              ),
            );
          }

          if (provider.orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.route, size: 64, color: AppColors.slate400),
                  const SizedBox(height: 16),
                  Text(
                    'Nenhuma OS atribuída hoje',
                    style: TextStyle(
                      color: AppColors.slate600,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                flex: 1,
                child: RouteMapWidget(
                  orders: provider.orders,
                  routeGeometry: provider.routePoints,
                  onMarkerTap: (order) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '${order.equipmentBrand ?? 'OS'} - ${order.problemDescription ?? ''}',
                        ),
                      ),
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: AppColors.surfaceDarkTheme,
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: AppColors.slate600),
                    const SizedBox(width: 8),
                    Text(
                      '${provider.orders.length} OS na rota',
                      style: TextStyle(color: AppColors.slate600),
                    ),
                    if (provider.currentRoute != null) ...[
                      const Spacer(),
                      Icon(Icons.straighten, size: 16, color: AppColors.slate600),
                      const SizedBox(width: 4),
                      Text(
                        '${(provider.currentRoute!.distanceMeters / 1000).toStringAsFixed(1)} km',
                        style: TextStyle(color: AppColors.slate600),
                      ),
                      const SizedBox(width: 16),
                      Icon(Icons.schedule, size: 16, color: AppColors.slate600),
                      const SizedBox(width: 4),
                      Text(
                        '${(provider.currentRoute!.durationSeconds / 60).toStringAsFixed(0)} min',
                        style: TextStyle(color: AppColors.slate600),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                flex: 1,
                child: ReorderableListView.builder(
                  itemCount: provider.orders.length,
                  onReorder: (oldIndex, newIndex) {
                    provider.reorderOrders(oldIndex, newIndex);
                    provider.calculateRoute();
                  },
                  itemBuilder: (context, index) {
                    final order = provider.orders[index];
                    return OrderRouteCard(
                      key: ValueKey(order.id.value),
                      order: order,
                      index: index,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => _OrderDetailScreen(order: order),
                          ),
                        );
                      },
                      onStart: () {
                        provider.removeOrder(index);
                        provider.calculateRoute();
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Rota iniciada!')),
          );
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.play_arrow, color: Color(0xFF0D0D0D)),
        label: const Text('Iniciar Rota', style: TextStyle(color: Color(0xFF0D0D0D), fontWeight: FontWeight.bold)),
      ),
    );
  }
}

class _OrderDetailScreen extends StatelessWidget {
  final dynamic order;

  const _OrderDetailScreen({required this.order});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDarkTheme,
      appBar: AppBar(title: const Text('Detalhes da OS')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              order.equipmentBrand ?? 'OS',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            if (order.problemDescription != null) ...[
              const SizedBox(height: 16),
              Text(
                'Problema:',
                style: TextStyle(
                  color: AppColors.slate600,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(order.problemDescription!),
            ],
            const SizedBox(height: 16),
            Text(
              'Tipo: ${order.orderType?.displayName ?? 'N/A'}',
              style: TextStyle(color: AppColors.slate600),
            ),
            Text(
              'Prioridade: ${order.priority?.displayName ?? 'N/A'}',
              style: TextStyle(color: AppColors.slate600),
            ),
            Text(
              'Status: ${order.status?.displayName ?? 'N/A'}',
              style: TextStyle(color: AppColors.slate600),
            ),
          ],
        ),
      ),
    );
  }
}

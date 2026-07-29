import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'package:latlong2/latlong.dart';
import '../../domain/domain.dart';
import '../../theme/app_colors.dart';

class RouteMapWidget extends StatefulWidget {
  final List<OrderEntity> orders;
  final List<LatLng> routeGeometry;
  final Function(OrderEntity)? onMarkerTap;
  final double height;

  const RouteMapWidget({
    super.key,
    required this.orders,
    this.routeGeometry = const [],
    this.onMarkerTap,
    this.height = 300,
  });

  @override
  State<RouteMapWidget> createState() => _RouteMapWidgetState();
}

class _RouteMapWidgetState extends State<RouteMapWidget> {
  static const String _storeName = 'fixit_tiles';
  late MapController _mapController;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _initFmtc();
  }

  Future<void> _initFmtc() async {
    await FMTCObjectBoxBackend().initialise();
    final store = FMTCStore(_storeName);
    await store.manage.create();
    if (mounted) {
      setState(() => _initialized = true);
      _fitBounds();
    }
  }

  void _fitBounds() {
    if (widget.routeGeometry.isNotEmpty) {
      final bounds = LatLngBounds.fromPoints(widget.routeGeometry);
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.all(50),
        ),
      );
    } else if (widget.orders.isNotEmpty) {
      final points = widget.orders
          .where((o) => o.equipmentId != null)
          .map((_) => const LatLng(-23.5, -46.6))
          .toList();
      if (points.isNotEmpty) {
        final bounds = LatLngBounds.fromPoints(points);
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: bounds,
            padding: const EdgeInsets.all(50),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: !_initialized
            ? const Center(child: CircularProgressIndicator())
            : FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: widget.routeGeometry.isNotEmpty
                      ? widget.routeGeometry.first
                      : const LatLng(-23.5, -46.6),
                  initialZoom: 13.0,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    tileProvider: FMTCTileProvider(
                      stores: {
                        _storeName: BrowseStoreStrategy.readUpdateCreate,
                      },
                    ),
                    userAgentPackageName: 'com.fixit.app',
                  ),
                  if (widget.routeGeometry.isNotEmpty)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: widget.routeGeometry,
                          color: AppColors.primary,
                          strokeWidth: 4.0,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: _buildMarkers(),
                  ),
                ],
              ),
      ),
    );
  }

  List<Marker> _buildMarkers() {
    return widget.orders.asMap().entries.map((entry) {
      final index = entry.key;
      final order = entry.value;
      return Marker(
        point: LatLng(-23.5 + (index * 0.01), -46.6 + (index * 0.01)),
        width: 48,
        height: 48,
        child: GestureDetector(
          onTap: () => widget.onMarkerTap?.call(order),
          child: _buildMarker(index + 1, order),
        ),
      );
    }).toList();
  }

  Widget _buildMarker(int number, OrderEntity order) {
    final isCompleted = order.status == OrderStatus.concluida;
    final color = isCompleted ? AppColors.success : AppColors.primary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.4),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            '$number',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
        if (order.equipmentBrand != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              boxShadow: const [
                BoxShadow(color: Colors.black26, blurRadius: 4),
              ],
            ),
            child: Text(
              order.equipmentBrand!,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }
}

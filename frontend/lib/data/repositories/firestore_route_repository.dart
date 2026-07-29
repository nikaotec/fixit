import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:fixit/domain/domain.dart';
import 'package:fixit/data/models/route_model.dart';
import 'package:fixit/data/repositories/firestore_equipment_repository.dart';

class FirestoreRouteRepository implements RouteRepository {
  static const String _osrmBaseUrl = 'https://router.project-osrm.org';
  static const String _cachePrefix = 'route_cache_';
  static const Duration _cacheTtl = Duration(hours: 24);

  final Map<String, dynamic> _memoryCache = {};
  final Map<String, DateTime> _cacheTimestamps = {};

  @override
  Future<RouteModel> calculateRoute(List<OrderEntity> orders) async {
    if (orders.isEmpty) {
      return RouteModel(
        routeId: DateTime.now().millisecondsSinceEpoch.toString(),
        geometry: [],
        distanceMeters: 0,
        durationSeconds: 0,
        legs: [],
      );
    }

    final equipmentRepo = FirestoreEquipmentRepository();
    final coordinates = <String>[];

    for (final order in orders) {
      final equipmentId = order.equipmentId;
      if (equipmentId == null) continue;

      try {
        final equipment = await equipmentRepo.getById(EquipmentId(equipmentId));
        if (equipment?.geolocation != null) {
          final geo = equipment!.geolocation!;
          coordinates.add('${geo.longitude},${geo.latitude}');
        }
      } catch (_) {
        continue;
      }
    }

    if (coordinates.length < 2) {
      return RouteModel(
        routeId: DateTime.now().millisecondsSinceEpoch.toString(),
        geometry: [],
        distanceMeters: 0,
        durationSeconds: 0,
        legs: [],
      );
    }

    final coordinateString = coordinates.join(';');
    final url = '$_osrmBaseUrl/route/v1/driving/$coordinateString?overview=full&geometries=polyline';

    try {
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final route = RouteModel.fromOsrmJson(json);

        final cacheKey = _generateOrdersHash(orders);
        await cacheRoute(route, cacheKey);

        return route;
      } else {
        throw Exception('OSRM API error: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to calculate route: $e');
    }
  }

  @override
  Future<RouteModel?> getCachedRoute(String ordersHash) async {
    final cacheKey = '$_cachePrefix$ordersHash';

    if (_memoryCache.containsKey(cacheKey)) {
      final timestamp = _cacheTimestamps[cacheKey];
      if (timestamp != null && DateTime.now().isBefore(timestamp.add(_cacheTtl))) {
        return _memoryCache[cacheKey] as RouteModel;
      }
      _memoryCache.remove(cacheKey);
      _cacheTimestamps.remove(cacheKey);
    }

    return null;
  }

  @override
  Future<void> cacheRoute(RouteModel route, String ordersHash) async {
    final cacheKey = '$_cachePrefix$ordersHash';
    _memoryCache[cacheKey] = route;
    _cacheTimestamps[cacheKey] = DateTime.now();
  }

  String _generateOrdersHash(List<OrderEntity> orders) {
    final ids = orders.map((o) => o.id.value).toList()..sort();
    return ids.join('_');
  }
}

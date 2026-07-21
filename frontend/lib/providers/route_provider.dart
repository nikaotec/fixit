import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:fixit/domain/domain.dart';
import 'package:fixit/data/models/route_model.dart';
import 'package:fixit/data/repositories/firestore_route_repository.dart';
import 'package:fixit/data/repositories/firestore_order_repository.dart';

class RouteProvider extends ChangeNotifier {
  List<OrderEntity> _orders = [];
  List<LatLng> _routePoints = [];
  RouteModel? _currentRoute;
  bool _isLoading = false;
  String? _error;

  final RouteRepository _routeRepository;
  final OrderRepository _orderRepository;

  RouteProvider({
    RouteRepository? routeRepository,
    OrderRepository? orderRepository,
  })  : _routeRepository = routeRepository ?? FirestoreRouteRepository(),
        _orderRepository = orderRepository ?? FirestoreOrderRepository();

  List<OrderEntity> get orders => _orders;
  List<LatLng> get routePoints => _routePoints;
  RouteModel? get currentRoute => _currentRoute;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadAssignedOrders() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final allOrders = await _orderRepository.getAll();
      _orders = allOrders.where((o) {
        return o.status == OrderStatus.atribuida ||
            o.status == OrderStatus.aberta;
      }).toList();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load orders: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> calculateRoute() async {
    if (_orders.isEmpty) {
      _currentRoute = null;
      _routePoints = [];
      notifyListeners();
      return;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final cacheKey = _generateOrdersHash(_orders);
      final cachedRoute = await _routeRepository.getCachedRoute(cacheKey);

      if (cachedRoute != null) {
        _currentRoute = cachedRoute;
        _routePoints = cachedRoute.geometry;
      } else {
        _currentRoute = await _routeRepository.calculateRoute(_orders);
        _routePoints = _currentRoute!.geometry;
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to calculate route: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  void reorderOrders(int oldIndex, int newIndex) {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final order = _orders.removeAt(oldIndex);
    _orders.insert(newIndex, order);
    notifyListeners();
  }

  void removeOrder(int index) {
    if (index >= 0 && index < _orders.length) {
      _orders.removeAt(index);
      notifyListeners();
    }
  }

  String _generateOrdersHash(List<OrderEntity> orders) {
    final ids = orders.map((o) => o.id.value).toList()..sort();
    return ids.join('_');
  }
}

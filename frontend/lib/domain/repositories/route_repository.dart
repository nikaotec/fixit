import 'package:fixit/domain/entities/order/order_entity.dart';
import 'package:fixit/data/models/route_model.dart';

abstract class RouteRepository {
  Future<RouteModel> calculateRoute(List<OrderEntity> orders);
  Future<RouteModel?> getCachedRoute(String ordersHash);
  Future<void> cacheRoute(RouteModel route, String ordersHash);
}

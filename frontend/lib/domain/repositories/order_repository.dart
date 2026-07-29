import 'package:fixit/domain/entities/order/order_entity.dart';
import 'package:fixit/domain/value_objects/order_id.dart';

abstract class OrderRepository {
  Future<List<OrderEntity>> getAll();
  Future<OrderEntity?> getById(OrderId id);
  Future<OrderEntity> save(OrderEntity order);
  Future<void> delete(OrderId id);
  Stream<List<OrderEntity>> watchAll();
  Stream<OrderEntity?> watchById(OrderId id);
}

class OrderNotFoundError extends Error {
  final OrderId id;
  OrderNotFoundError(this.id);
  
  @override
  String toString() => 'Ordem não encontrada: ${id.value}';
}
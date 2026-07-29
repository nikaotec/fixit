import 'package:fixit/domain/entities/order_event/order_event_entity.dart';
import 'package:fixit/domain/value_objects/order_id.dart';
import 'package:fixit/domain/value_objects/order_event_type.dart';

abstract class OrderEventRepository {
  Future<List<OrderEventEntity>> getByOrderId(OrderId orderId);
  Future<List<OrderEventEntity>> getByOrderIdAndType(OrderId orderId, EventType type);
  Future<OrderEventEntity> save(OrderEventEntity event);
  Stream<List<OrderEventEntity>> watchByOrderId(OrderId orderId);
}
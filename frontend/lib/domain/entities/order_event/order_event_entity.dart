import 'package:fixit/domain/value_objects/order_event_id.dart';
import 'package:fixit/domain/value_objects/order_id.dart';
import 'package:fixit/domain/value_objects/order_event_type.dart';

class OrderEventEntity {
  final OrderEventId id;
  final OrderId orderId;
  final EventType type;
  final String userId;
  final DateTime timestamp;
  final Map<String, dynamic>? payload;

  const OrderEventEntity({
    required this.id,
    required this.orderId,
    required this.type,
    required this.userId,
    required this.timestamp,
    this.payload,
  });

  OrderEventEntity copyWith({
    OrderEventId? id,
    OrderId? orderId,
    EventType? type,
    String? userId,
    DateTime? timestamp,
    Map<String, dynamic>? payload,
  }) {
    return OrderEventEntity(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      type: type ?? this.type,
      userId: userId ?? this.userId,
      timestamp: timestamp ?? this.timestamp,
      payload: payload ?? this.payload,
    );
  }
}
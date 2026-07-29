import 'package:ulid/ulid.dart';

final class OrderEventId {
  final String value;

  const OrderEventId(this.value);

  factory OrderEventId.generate() => OrderEventId(Ulid().toString());

  factory OrderEventId.fromString(String id) => OrderEventId(id);

  bool get isValid => value.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OrderEventId && runtimeType == other.runtimeType && value == other.value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'OrderEventId($value)';
}
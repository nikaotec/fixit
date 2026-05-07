import 'dart:math';

final class OrderId {
  final String value;
  
  const OrderId(this.value);
  
  factory OrderId.generate() {
    final now = DateTime.now();
    final datePart = '${now.year.toString().substring(2)}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final randomPart = Random().nextInt(9999).toString().padLeft(4, '0');
    return OrderId('OS-$datePart-$randomPart');
  }
  
  factory OrderId.fromString(String id) => OrderId(id);
  
  bool get isValid => value.isNotEmpty && value.length >= 10;
  
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OrderId &&
          runtimeType == other.runtimeType &&
          value == other.value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'OrderId($value)';
}
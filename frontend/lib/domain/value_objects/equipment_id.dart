import 'package:ulid/ulid.dart';

final class EquipmentId {
  final String value;

  const EquipmentId(this.value);

  factory EquipmentId.generate() => EquipmentId(Ulid().toString());

  factory EquipmentId.fromString(String id) => EquipmentId(id);

  bool get isValid => value.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EquipmentId && runtimeType == other.runtimeType && value == other.value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'EquipmentId($value)';
}
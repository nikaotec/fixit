import 'package:ulid/ulid.dart';

final class TechnicianId {
  final String value;

  const TechnicianId(this.value);

  factory TechnicianId.generate() => TechnicianId(Ulid().toString());

  factory TechnicianId.fromString(String id) => TechnicianId(id);

  bool get isValid => value.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TechnicianId && runtimeType == other.runtimeType && value == other.value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'TechnicianId($value)';
}
import 'package:ulid/ulid.dart';

final class ClientId {
  final String value;

  const ClientId(this.value);

  factory ClientId.generate() => ClientId(Ulid().toString());

  factory ClientId.fromString(String id) => ClientId(id);

  bool get isValid => value.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClientId && runtimeType == other.runtimeType && value == other.value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'ClientId($value)';
}
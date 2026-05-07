import 'package:ulid/ulid.dart';

final class QuotationId {
  final String value;

  const QuotationId(this.value);

  factory QuotationId.generate() => QuotationId(Ulid().toString());

  factory QuotationId.fromString(String id) => QuotationId(id);

  bool get isValid => value.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuotationId && runtimeType == other.runtimeType && value == other.value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'QuotationId($value)';
}
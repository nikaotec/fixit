import 'package:fixit/domain/value_objects/quotation_id.dart';
import 'package:fixit/domain/value_objects/order_id.dart';

enum QuotationStatus {
  draft,
  sent,
  approved,
  rejected;

  static QuotationStatus fromString(String value) {
    return QuotationStatus.values.firstWhere(
      (e) => e.name == value.toLowerCase(),
      orElse: () => QuotationStatus.draft,
    );
  }
}

class QuotationItemEntity {
  final String id;
  final String name;
  final double price;
  final int quantity;
  final String? searchTag;
  final String? storeLink;

  const QuotationItemEntity({
    required this.id,
    required this.name,
    required this.price,
    this.quantity = 1,
    this.searchTag,
    this.storeLink,
  });

  double get total => price * quantity;

  QuotationItemEntity copyWith({
    String? id,
    String? name,
    double? price,
    int? quantity,
    String? searchTag,
    String? storeLink,
  }) {
    return QuotationItemEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      searchTag: searchTag ?? this.searchTag,
      storeLink: storeLink ?? this.storeLink,
    );
  }
}

class QuotationLaborEntity {
  final String id;
  final String description;
  final double pricePerHour;
  final double hours;

  const QuotationLaborEntity({
    required this.id,
    required this.description,
    required this.pricePerHour,
    this.hours = 1.0,
  });

  double get total => pricePerHour * hours;

  QuotationLaborEntity copyWith({
    String? id,
    String? description,
    double? pricePerHour,
    double? hours,
  }) {
    return QuotationLaborEntity(
      id: id ?? this.id,
      description: description ?? this.description,
      pricePerHour: pricePerHour ?? this.pricePerHour,
      hours: hours ?? this.hours,
    );
  }
}

class QuotationEntity {
  final QuotationId id;
  final OrderId orderId;
  final QuotationStatus status;
  final List<QuotationItemEntity> items;
  final List<QuotationLaborEntity> labor;
  final double discount;
  final String? signatureUrl;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? approvedAt;

  const QuotationEntity({
    required this.id,
    required this.orderId,
    this.status = QuotationStatus.draft,
    this.items = const [],
    this.labor = const [],
    this.discount = 0.0,
    this.signatureUrl,
    required this.createdAt,
    this.updatedAt,
    this.approvedAt,
  });

  double get subtotalItems => items.fold(0.0, (sum, item) => sum + item.total);
  double get subtotalLabor => labor.fold(0.0, (sum, l) => sum + l.total);
  double get totalAmount => (subtotalItems + subtotalLabor) - discount;

  bool get isValid => orderId.isValid && id.isValid;

  QuotationEntity copyWith({
    QuotationId? id,
    OrderId? orderId,
    QuotationStatus? status,
    List<QuotationItemEntity>? items,
    List<QuotationLaborEntity>? labor,
    double? discount,
    String? signatureUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? approvedAt,
  }) {
    return QuotationEntity(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      status: status ?? this.status,
      items: items ?? this.items,
      labor: labor ?? this.labor,
      discount: discount ?? this.discount,
      signatureUrl: signatureUrl ?? this.signatureUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      approvedAt: approvedAt ?? this.approvedAt,
    );
  }
}
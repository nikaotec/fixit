import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fixit/domain/domain.dart';

class QuotationMapper {
  static QuotationEntity fromMap(Map<String, dynamic> map, String docId) {
    final items = (map['items'] as List<dynamic>? ?? [])
        .map((i) => _itemFromMap(i as Map<String, dynamic>))
        .toList();

    final labor = (map['labor'] as List<dynamic>? ?? [])
        .map((l) => _laborFromMap(l as Map<String, dynamic>))
        .toList();

    final createdAtVal = _parseTimestamp(map['createdAt']) ?? DateTime.now();

    return QuotationEntity(
      id: QuotationId(map['id']?.toString() ?? docId),
      orderId: OrderId(map['orderId']?.toString() ?? map['orderId'] ?? ''),
      status: QuotationStatus.fromString(map['status'] ?? 'draft'),
      items: items,
      labor: labor,
      discount: (map['discount'] as num?)?.toDouble() ?? 0.0,
      signatureUrl: map['signatureUrl'],
      createdAt: createdAtVal,
      updatedAt: _parseTimestamp(map['updatedAt']),
      approvedAt: _parseTimestamp(map['approvedAt']),
    );
  }

  static Map<String, dynamic> toMap(QuotationEntity quotation) {
    return {
      'id': quotation.id.value,
      'orderId': quotation.orderId.value,
      'status': quotation.status.name,
      'items': quotation.items.map(_itemToMap).toList(),
      'labor': quotation.labor.map(_laborToMap).toList(),
      'discount': quotation.discount,
      if (quotation.signatureUrl != null) 'signatureUrl': quotation.signatureUrl,
      'createdAt': Timestamp.fromDate(quotation.createdAt),
      if (quotation.updatedAt != null)
        'updatedAt': Timestamp.fromDate(quotation.updatedAt!),
      if (quotation.approvedAt != null)
        'approvedAt': Timestamp.fromDate(quotation.approvedAt!),
    };
  }

  static QuotationItemEntity _itemFromMap(Map<String, dynamic> map) {
    return QuotationItemEntity(
      id: map['id']?.toString() ?? '',
      name: map['name'] ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      quantity: map['quantity'] as int? ?? 1,
      searchTag: map['searchTag'],
      storeLink: map['storeLink'],
    );
  }

  static Map<String, dynamic> _itemToMap(QuotationItemEntity item) {
    return {
      'id': item.id,
      'name': item.name,
      'price': item.price,
      'quantity': item.quantity,
      if (item.searchTag != null) 'searchTag': item.searchTag,
      if (item.storeLink != null) 'storeLink': item.storeLink,
    };
  }

  static QuotationLaborEntity _laborFromMap(Map<String, dynamic> map) {
    return QuotationLaborEntity(
      id: map['id']?.toString() ?? '',
      description: map['description'] ?? '',
      pricePerHour: (map['pricePerHour'] as num?)?.toDouble() ?? 0.0,
      hours: (map['hours'] as num?)?.toDouble() ?? 1.0,
    );
  }

  static Map<String, dynamic> _laborToMap(QuotationLaborEntity labor) {
    return {
      'id': labor.id,
      'description': labor.description,
      'pricePerHour': labor.pricePerHour,
      'hours': labor.hours,
    };
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (_) {
        return null;
      }
    }
    return null;
  }
}
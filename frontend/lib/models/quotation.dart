import 'package:cloud_firestore/cloud_firestore.dart';

enum QuotationStatus { draft, sent, approved, rejected }

class QuotationItem {
  final String id;
  final String name;
  final int quantity;
  final double unitPrice;
  final String? affiliateUrl;

  QuotationItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    this.affiliateUrl,
  });

  double get totalPrice => quantity * unitPrice;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'affiliateUrl': affiliateUrl,
    };
  }

  factory QuotationItem.fromMap(Map<String, dynamic> map) {
    return QuotationItem(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      quantity: map['quantity']?.toInt() ?? 0,
      unitPrice: map['unitPrice']?.toDouble() ?? 0.0,
      affiliateUrl: map['affiliateUrl'],
    );
  }
}

class QuotationModel {
  final String id;
  final String orderId;
  final String technicianId;
  final List<QuotationItem> items;
  final double laborCost;
  final double discount;
  final QuotationStatus status;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? customerSignatureUrl;

  QuotationModel({
    required this.id,
    required this.orderId,
    required this.technicianId,
    this.items = const [],
    this.laborCost = 0.0,
    this.discount = 0.0,
    this.status = QuotationStatus.draft,
    required this.createdAt,
    this.updatedAt,
    this.customerSignatureUrl,
  });

  double get partsTotal => items.fold(0, (sum, item) => sum + item.totalPrice);
  double get grandTotal => partsTotal + laborCost - discount;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'orderId': orderId,
      'technicianId': technicianId,
      'items': items.map((x) => x.toMap()).toList(),
      'laborCost': laborCost,
      'discount': discount,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'customerSignatureUrl': customerSignatureUrl,
    };
  }

  factory QuotationModel.fromMap(Map<String, dynamic> map, String documentId) {
    return QuotationModel(
      id: documentId,
      orderId: map['orderId'] ?? '',
      technicianId: map['technicianId'] ?? '',
      items: List<QuotationItem>.from(
        (map['items'] as List<dynamic>? ?? []).map<QuotationItem>(
          (x) => QuotationItem.fromMap(x as Map<String, dynamic>),
        ),
      ),
      laborCost: map['laborCost']?.toDouble() ?? 0.0,
      discount: map['discount']?.toDouble() ?? 0.0,
      status: QuotationStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => QuotationStatus.draft,
      ),
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: map['updatedAt'] != null
          ? (map['updatedAt'] as Timestamp).toDate()
          : null,
      customerSignatureUrl: map['customerSignatureUrl'],
    );
  }

  QuotationModel copyWith({
    String? id,
    String? orderId,
    String? technicianId,
    List<QuotationItem>? items,
    double? laborCost,
    double? discount,
    QuotationStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? customerSignatureUrl,
  }) {
    return QuotationModel(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      technicianId: technicianId ?? this.technicianId,
      items: items ?? this.items,
      laborCost: laborCost ?? this.laborCost,
      discount: discount ?? this.discount,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      customerSignatureUrl: customerSignatureUrl ?? this.customerSignatureUrl,
    );
  }
}

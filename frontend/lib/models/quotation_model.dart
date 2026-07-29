class QuotationItem {
  String id;
  String name;
  double price;
  int quantity;
  String? searchTag; // Ex: 'Compressor', 'Disjuntor'
  String? storeLink; // Optional pre-fetched link

  QuotationItem({
    required this.id,
    required this.name,
    required this.price,
    this.quantity = 1,
    this.searchTag,
    this.storeLink,
  });

  double get total => price * quantity;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'quantity': quantity,
      'searchTag': searchTag,
      'storeLink': storeLink,
    };
  }

  factory QuotationItem.fromMap(Map<String, dynamic> map) {
    return QuotationItem(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      price: (map['price'] ?? 0.0).toDouble(),
      quantity: map['quantity']?.toInt() ?? 1,
      searchTag: map['searchTag'],
      storeLink: map['storeLink'],
    );
  }
}

class QuotationLabor {
  String id;
  String description;
  double price;
  double hours;

  QuotationLabor({
    required this.id,
    required this.description,
    required this.price,
    this.hours = 1.0,
  });

  double get total => price * hours;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'description': description,
      'price': price,
      'hours': hours,
    };
  }

  factory QuotationLabor.fromMap(Map<String, dynamic> map) {
    return QuotationLabor(
      id: map['id'] ?? '',
      description: map['description'] ?? '',
      price: (map['price'] ?? 0.0).toDouble(),
      hours: (map['hours'] ?? 1.0).toDouble(),
    );
  }
}

class QuotationModel {
  String id;
  String orderId;
  String status; // 'draft', 'sent', 'approved', 'rejected'
  List<QuotationItem> items;
  List<QuotationLabor> labor;
  double? discount;
  String? signatureUrl;
  DateTime createdAt;
  DateTime? updatedAt;
  DateTime? approvedAt;

  QuotationModel({
    required this.id,
    required this.orderId,
    this.status = 'draft',
    this.items = const [],
    this.labor = const [],
    this.discount = 0.0,
    this.signatureUrl,
    DateTime? createdAt,
    this.updatedAt,
    this.approvedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  double get subtotalItems => items.fold(0.0, (sum, item) => sum + item.total);
  double get subtotalLabor => labor.fold(0.0, (sum, l) => sum + l.total);
  double get totalAmount => (subtotalItems + subtotalLabor) - (discount ?? 0.0);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'orderId': orderId,
      'status': status,
      'items': items.map((x) => x.toMap()).toList(),
      'labor': labor.map((x) => x.toMap()).toList(),
      'discount': discount,
      'signatureUrl': signatureUrl,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'approvedAt': approvedAt?.toIso8601String(),
    };
  }

  factory QuotationModel.fromMap(Map<String, dynamic> map, String id) {
    return QuotationModel(
      id: id,
      orderId: map['orderId'] ?? '',
      status: map['status'] ?? 'draft',
      items: List<QuotationItem>.from(
        (map['items'] ?? []).map((x) => QuotationItem.fromMap(x)),
      ),
      labor: List<QuotationLabor>.from(
        (map['labor'] ?? []).map((x) => QuotationLabor.fromMap(x)),
      ),
      discount: (map['discount'] ?? 0.0).toDouble(),
      signatureUrl: map['signatureUrl'],
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'])
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.parse(map['updatedAt'])
          : null,
      approvedAt: map['approvedAt'] != null
          ? DateTime.parse(map['approvedAt'])
          : null,
    );
  }
}

class InventoryItem {
  final String id;
  final String name;
  final String? code;
  final String? description;
  final double? price;
  final int stockQuantity;
  final String? affiliateUrl;

  InventoryItem({
    required this.id,
    required this.name,
    this.code,
    this.description,
    this.price,
    this.stockQuantity = 0,
    this.affiliateUrl,
  });

  factory InventoryItem.fromMap(Map<String, dynamic> map, String docId) {
    return InventoryItem(
      id: docId.isNotEmpty ? docId : (map['id']?.toString() ?? ''),
      name: map['name'] ?? map['nome'] ?? '',
      code: map['code'] ?? map['codigo'],
      description: map['description'] ?? map['descricao'],
      price: (map['price'] ?? map['preco'] as num?)?.toDouble(),
      stockQuantity: map['stockQuantity'] ?? map['estoque'] ?? 0,
      affiliateUrl: map['affiliateUrl'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      if (code != null) 'code': code,
      if (description != null) 'description': description,
      if (price != null) 'price': price,
      'stockQuantity': stockQuantity,
      if (affiliateUrl != null) 'affiliateUrl': affiliateUrl,
    };
  }
}

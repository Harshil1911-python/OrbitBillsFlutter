class ProductVariant {
  final int? id;
  final int productId;
  final String name;
  final String sku;
  final String barcode;
  final double? price;
  final double? costPrice;
  final double stock;
  final String? createdAt;

  ProductVariant({
    this.id,
    required this.productId,
    required this.name,
    this.sku = '',
    this.barcode = '',
    this.price,
    this.costPrice,
    this.stock = 0,
    this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'product_id': productId,
        'name': name,
        'sku': sku,
        'barcode': barcode,
        'price': price,
        'cost_price': costPrice,
        'stock': stock,
        'created_at': createdAt ?? DateTime.now().toIso8601String(),
      };

  factory ProductVariant.fromMap(Map<String, dynamic> m) => ProductVariant(
        id: m['id'] as int?,
        productId: m['product_id'] as int? ?? 0,
        name: m['name'] as String? ?? '',
        sku: m['sku'] as String? ?? '',
        barcode: m['barcode'] as String? ?? '',
        price: (m['price'] as num?)?.toDouble(),
        costPrice: (m['cost_price'] as num?)?.toDouble(),
        stock: (m['stock'] as num?)?.toDouble() ?? 0,
        createdAt: m['created_at'] as String?,
      );
}

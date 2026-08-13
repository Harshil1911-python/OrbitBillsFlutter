class Product {
  final int? id;
  final String name;
  final String brand;
  final String category;
  final String unit;
  final double price;
  final double costPrice;
  final double stock;
  final double? lowStockLimit;
  final int? taxSlabId;
  final String sku;
  final String barcode;
  final String hsnCode;
  final String notes;
  final String? expiryDate;
  final String? createdAt;
  final String? updatedAt;

  Product({
    this.id,
    required this.name,
    this.brand = '',
    this.category = '',
    this.unit = 'pcs',
    this.price = 0,
    this.costPrice = 0,
    this.stock = 0,
    this.lowStockLimit,
    this.taxSlabId,
    this.sku = '',
    this.barcode = '',
    this.hsnCode = '',
    this.notes = '',
    this.expiryDate,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'brand': brand,
        'category': category,
        'unit': unit,
        'price': price,
        'cost_price': costPrice,
        'stock': stock,
        'low_stock_limit': lowStockLimit,
        'tax_slab_id': taxSlabId,
        'sku': sku,
        'barcode': barcode,
        'hsn_code': hsnCode,
        'notes': notes,
        'expiry_date': expiryDate,
        'created_at': createdAt ?? DateTime.now().toIso8601String(),
        'updated_at': updatedAt ?? DateTime.now().toIso8601String(),
      };

  factory Product.fromMap(Map<String, dynamic> m) => Product(
        id: m['id'] as int?,
        name: m['name'] as String? ?? '',
        brand: m['brand'] as String? ?? '',
        category: m['category'] as String? ?? '',
        unit: m['unit'] as String? ?? 'pcs',
        price: (m['price'] as num?)?.toDouble() ?? 0,
        costPrice: (m['cost_price'] as num?)?.toDouble() ?? 0,
        stock: (m['stock'] as num?)?.toDouble() ?? 0,
        lowStockLimit: (m['low_stock_limit'] as num?)?.toDouble(),
        taxSlabId: m['tax_slab_id'] as int?,
        sku: m['sku'] as String? ?? '',
        barcode: m['barcode'] as String? ?? '',
        hsnCode: m['hsn_code'] as String? ?? '',
        notes: m['notes'] as String? ?? '',
        expiryDate: m['expiry_date'] as String?,
        createdAt: m['created_at'] as String?,
        updatedAt: m['updated_at'] as String?,
      );

  Product copyWith({
    int? id,
    String? name,
    String? brand,
    String? category,
    String? unit,
    double? price,
    double? costPrice,
    double? stock,
    double? lowStockLimit,
    int? taxSlabId,
    String? sku,
    String? barcode,
    String? hsnCode,
    String? notes,
    String? expiryDate,
  }) =>
      Product(
        id: id ?? this.id,
        name: name ?? this.name,
        brand: brand ?? this.brand,
        category: category ?? this.category,
        unit: unit ?? this.unit,
        price: price ?? this.price,
        costPrice: costPrice ?? this.costPrice,
        stock: stock ?? this.stock,
        lowStockLimit: lowStockLimit ?? this.lowStockLimit,
        taxSlabId: taxSlabId ?? this.taxSlabId,
        sku: sku ?? this.sku,
        barcode: barcode ?? this.barcode,
        hsnCode: hsnCode ?? this.hsnCode,
        notes: notes ?? this.notes,
        expiryDate: expiryDate ?? this.expiryDate,
        createdAt: createdAt,
        updatedAt: DateTime.now().toIso8601String(),
      );
}

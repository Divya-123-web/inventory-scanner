class Product {
  final int? id;
  final String productId;
  final String name;
  final String category;
  final double price;
  final int quantity;
  final int lowStockThreshold;
  final String createdAt;

  const Product({
    this.id,
    required this.productId,
    required this.name,
    required this.category,
    required this.price,
    required this.quantity,
    this.lowStockThreshold = 5,
    required this.createdAt,
  });

  /// True when stock is at or below the low-stock limit.
  bool get isLowStock => quantity <= lowStockThreshold;

  /// Converts a Product into a Map so it can be saved in SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'productId': productId,
      'name': name,
      'category': category,
      'price': price,
      'quantity': quantity,
      'lowStockThreshold': lowStockThreshold,
      'createdAt': createdAt,
    };
  }

  /// Builds a Product from a row read from SQLite.
  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as int?,
      productId: map['productId'] as String,
      name: map['name'] as String,
      category: map['category'] as String,
      price: (map['price'] as num).toDouble(),
      quantity: map['quantity'] as int,
      lowStockThreshold: map['lowStockThreshold'] as int,
      createdAt: map['createdAt'] as String,
    );
  }

  /// Returns a copy of this product with some fields changed.
  Product copyWith({
    int? id,
    String? productId,
    String? name,
    String? category,
    double? price,
    int? quantity,
    int? lowStockThreshold,
    String? createdAt,
  }) {
    return Product(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      name: name ?? this.name,
      category: category ?? this.category,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
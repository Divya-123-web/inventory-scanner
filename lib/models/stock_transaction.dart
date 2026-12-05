class StockTransaction {
  final int? id;
  final String productId;
  final String productName;
  final String type; // ADDED, INCREASE, DECREASE, EDITED, DELETED
  final int quantityChange;
  final int quantityBefore;
  final int quantityAfter;
  final String note;
  final String createdAt;

  const StockTransaction({
    this.id,
    required this.productId,
    required this.productName,
    required this.type,
    required this.quantityChange,
    required this.quantityBefore,
    required this.quantityAfter,
    this.note = '',
    required this.createdAt,
  });

  /// Converts the transaction into a Map for saving in SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'productId': productId,
      'productName': productName,
      'type': type,
      'quantityChange': quantityChange,
      'quantityBefore': quantityBefore,
      'quantityAfter': quantityAfter,
      'note': note,
      'createdAt': createdAt,
    };
  }

  /// Builds a transaction from a row read from SQLite.
  factory StockTransaction.fromMap(Map<String, dynamic> map) {
    return StockTransaction(
      id: map['id'] as int?,
      productId: map['productId'] as String,
      productName: map['productName'] as String,
      type: map['type'] as String,
      quantityChange: map['quantityChange'] as int,
      quantityBefore: map['quantityBefore'] as int,
      quantityAfter: map['quantityAfter'] as int,
      note: (map['note'] as String?) ?? '',
      createdAt: map['createdAt'] as String,
    );
  }
}
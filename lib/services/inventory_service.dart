import 'package:inventory_scanner/database/database_helper.dart';
import 'package:inventory_scanner/models/product.dart';
import 'package:inventory_scanner/models/stock_transaction.dart';

/// Thrown when user input is not valid. The message can be shown to the user.
class ValidationException implements Exception {
  final String message;
  ValidationException(this.message);

  @override
  String toString() => message;
}

class InventoryService {
  InventoryService._internal();
  static final InventoryService instance = InventoryService._internal();

  final DatabaseHelper _db = DatabaseHelper.instance;

  // ---------------------------------------------------------------------------
  // Products
  // ---------------------------------------------------------------------------

  Future<Product> addProduct({
    required String productId,
    required String name,
    required String category,
    required double price,
    required int quantity,
    int lowStockThreshold = 5,
  }) async {
    final cleanId = productId.trim();
    final cleanName = name.trim();
    final cleanCategory = category.trim();

    _validateFields(
      productId: cleanId,
      name: cleanName,
      category: cleanCategory,
      price: price,
      quantity: quantity,
      lowStockThreshold: lowStockThreshold,
    );

    final product = Product(
      productId: cleanId,
      name: cleanName,
      category: cleanCategory,
      price: price,
      quantity: quantity,
      lowStockThreshold: lowStockThreshold,
      createdAt: DateTime.now().toIso8601String(),
    );

    final newId = await _db.insertProduct(product);
    return product.copyWith(id: newId);
  }

  /// Edits name, category, price and low-stock limit.
  /// Quantity is changed only through [increaseStock] / [decreaseStock].
  Future<Product> editProduct(
    Product existing, {
    required String name,
    required String category,
    required double price,
    required int lowStockThreshold,
  }) async {
    final cleanName = name.trim();
    final cleanCategory = category.trim();

    _validateFields(
      productId: existing.productId,
      name: cleanName,
      category: cleanCategory,
      price: price,
      quantity: existing.quantity,
      lowStockThreshold: lowStockThreshold,
    );

    final updated = existing.copyWith(
      name: cleanName,
      category: cleanCategory,
      price: price,
      lowStockThreshold: lowStockThreshold,
    );
    await _db.updateProduct(updated);
    return updated;
  }

  Future<void> deleteProduct(Product product) async {
    final id = product.id;
    if (id == null) {
      throw ValidationException('This product has not been saved yet.');
    }
    await _db.deleteProduct(id);
  }

  Future<List<Product>> getProducts({
    String query = '',
    String? category,
    bool lowStockOnly = false,
  }) {
    return _db.searchProducts(
      query: query,
      category: category,
      lowStockOnly: lowStockOnly,
    );
  }

  /// Looks up a product by the ID read from a QR code or typed manually.
  Future<Product?> findByProductId(String productId) {
    final clean = productId.trim();
    if (clean.isEmpty) return Future.value(null);
    return _db.getProductByProductId(clean);
  }

  Future<List<String>> getCategories() => _db.getCategories();

  // ---------------------------------------------------------------------------
  // Stock
  // ---------------------------------------------------------------------------

  Future<Product> increaseStock(
    Product product,
    int amount, {
    String note = '',
  }) {
    _validateAmount(amount);
    return _db.adjustStock(
      productId: product.productId,
      amount: amount,
      increase: true,
      note: note.trim(),
    );
  }

  Future<Product> decreaseStock(
    Product product,
    int amount, {
    String note = '',
  }) {
    _validateAmount(amount);
    return _db.adjustStock(
      productId: product.productId,
      amount: amount,
      increase: false,
      note: note.trim(),
    );
  }

  // ---------------------------------------------------------------------------
  // History and dashboard
  // ---------------------------------------------------------------------------

  Future<List<StockTransaction>> getRecentActivity({int limit = 10}) {
    return _db.getRecentHistory(limit: limit);
  }

  Future<List<StockTransaction>> getHistoryFor(Product product) {
    return _db.getHistoryForProduct(product.productId);
  }

  Future<Map<String, int>> getDashboardStats() => _db.getStats();

  // ---------------------------------------------------------------------------
  // Error messages
  // ---------------------------------------------------------------------------

  /// Converts any error into a short message that is safe to show to the user.
  static String friendlyError(Object error) {
    if (error is ValidationException ||
        error is DuplicateProductException ||
        error is ProductNotFoundException ||
        error is InsufficientStockException) {
      return error.toString();
    }
    return 'Something went wrong while accessing the database. '
        'Please try again.';
  }

  // ---------------------------------------------------------------------------
  // Validation helpers
  // ---------------------------------------------------------------------------

  void _validateAmount(int amount) {
    if (amount <= 0) {
      throw ValidationException('Enter a quantity greater than zero.');
    }
  }

  void _validateFields({
    required String productId,
    required String name,
    required String category,
    required double price,
    required int quantity,
    required int lowStockThreshold,
  }) {
    if (productId.isEmpty) {
      throw ValidationException('Product ID is required.');
    }
    if (productId.length > 50) {
      throw ValidationException('Product ID must be 50 characters or fewer.');
    }
    if (name.isEmpty) {
      throw ValidationException('Product name is required.');
    }
    if (category.isEmpty) {
      throw ValidationException('Category is required.');
    }
    if (price.isNaN || price.isInfinite || price < 0) {
      throw ValidationException('Price must be zero or more.');
    }
    if (quantity < 0) {
      throw ValidationException('Quantity cannot be negative.');
    }
    if (lowStockThreshold < 0) {
      throw ValidationException('Low-stock limit cannot be negative.');
    }
  }
}
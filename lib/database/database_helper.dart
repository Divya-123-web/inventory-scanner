import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'package:inventory_scanner/models/product.dart';
import 'package:inventory_scanner/models/stock_transaction.dart';

/// Thrown when a product ID already exists.
class DuplicateProductException implements Exception {
  final String productId;
  DuplicateProductException(this.productId);

  @override
  String toString() => 'A product with ID "$productId" already exists.';
}

/// Thrown when a product cannot be found.
class ProductNotFoundException implements Exception {
  final String productId;
  ProductNotFoundException(this.productId);

  @override
  String toString() => 'Product "$productId" was not found.';
}

/// Thrown when a stock decrease would make the quantity negative.
class InsufficientStockException implements Exception {
  final int available;
  final int requested;
  InsufficientStockException(this.available, this.requested);

  @override
  String toString() =>
      'Not enough stock. Available: $available, requested: $requested.';
}

class DatabaseHelper {
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'inventory_scanner.db');
    return openDatabase(path, version: 1, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        productId TEXT NOT NULL UNIQUE COLLATE NOCASE,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        price REAL NOT NULL,
        quantity INTEGER NOT NULL CHECK (quantity >= 0),
        lowStockThreshold INTEGER NOT NULL DEFAULT 5,
        createdAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE stock_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        productId TEXT NOT NULL,
        productName TEXT NOT NULL,
        type TEXT NOT NULL,
        quantityChange INTEGER NOT NULL,
        quantityBefore INTEGER NOT NULL,
        quantityAfter INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        createdAt TEXT NOT NULL
      )
    ''');
  }

  Future<void> _log(DatabaseExecutor executor, StockTransaction t) async {
    final map = t.toMap()..remove('id');
    await executor.insert('stock_history', map);
  }

  String _now() => DateTime.now().toIso8601String();

  // ---------------------------------------------------------------------------
  // Products
  // ---------------------------------------------------------------------------

  /// Adds a new product. Throws [DuplicateProductException] if the ID exists.
  Future<int> insertProduct(Product product) async {
    final db = await database;
    return db.transaction<int>((txn) async {
      final existing = await txn.query(
        'products',
        where: 'productId = ?',
        whereArgs: [product.productId],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        throw DuplicateProductException(product.productId);
      }

      final map = product.toMap()..remove('id');
      final newId = await txn.insert('products', map);

      await _log(
        txn,
        StockTransaction(
          productId: product.productId,
          productName: product.name,
          type: 'ADDED',
          quantityChange: product.quantity,
          quantityBefore: 0,
          quantityAfter: product.quantity,
          note: 'Product added',
          createdAt: _now(),
        ),
      );
      return newId;
    });
  }

  /// Updates name, category, price, quantity and low-stock limit.
  /// The product ID itself cannot be changed.
  Future<void> updateProduct(Product product) async {
    if (product.id == null) {
      throw ArgumentError('Cannot update a product without a database id.');
    }
    if (product.quantity < 0) {
      throw ArgumentError('Quantity cannot be negative.');
    }

    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'products',
        where: 'id = ?',
        whereArgs: [product.id],
        limit: 1,
      );
      if (rows.isEmpty) throw ProductNotFoundException(product.productId);
      final old = Product.fromMap(rows.first);

      await txn.update(
        'products',
        {
          'name': product.name,
          'category': product.category,
          'price': product.price,
          'quantity': product.quantity,
          'lowStockThreshold': product.lowStockThreshold,
        },
        where: 'id = ?',
        whereArgs: [product.id],
      );

      await _log(
        txn,
        StockTransaction(
          productId: old.productId,
          productName: product.name,
          type: 'EDITED',
          quantityChange: product.quantity - old.quantity,
          quantityBefore: old.quantity,
          quantityAfter: product.quantity,
          note: 'Product details edited',
          createdAt: _now(),
        ),
      );
    });
  }

  /// Deletes a product and records the deletion in the history.
  Future<void> deleteProduct(int id) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'products',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) throw ProductNotFoundException('#$id');
      final old = Product.fromMap(rows.first);

      await txn.delete('products', where: 'id = ?', whereArgs: [id]);

      await _log(
        txn,
        StockTransaction(
          productId: old.productId,
          productName: old.name,
          type: 'DELETED',
          quantityChange: -old.quantity,
          quantityBefore: old.quantity,
          quantityAfter: 0,
          note: 'Product deleted',
          createdAt: _now(),
        ),
      );
    });
  }

  Future<List<Product>> getAllProducts() async {
    final db = await database;
    final rows = await db.query('products', orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(Product.fromMap).toList();
  }

  /// Finds one product by its product ID (the value stored in the QR code).
  Future<Product?> getProductByProductId(String productId) async {
    final db = await database;
    final rows = await db.query(
      'products',
      where: 'productId = ?',
      whereArgs: [productId.trim()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Product.fromMap(rows.first);
  }

  /// Searches by name or product ID, with optional category and low-stock filters.
  Future<List<Product>> searchProducts({
    String query = '',
    String? category,
    bool lowStockOnly = false,
  }) async {
    final db = await database;
    final where = <String>[];
    final args = <Object>[];

    final q = query.trim();
    if (q.isNotEmpty) {
      where.add('(name LIKE ? OR productId LIKE ?)');
      args.add('%$q%');
      args.add('%$q%');
    }
    if (category != null && category.isNotEmpty) {
      where.add('category = ?');
      args.add(category);
    }
    if (lowStockOnly) {
      where.add('quantity <= lowStockThreshold');
    }

    final rows = await db.query(
      'products',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<List<String>> getCategories() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT DISTINCT category FROM products ORDER BY category COLLATE NOCASE',
    );
    return rows.map((r) => r['category'] as String).toList();
  }

  // ---------------------------------------------------------------------------
  // Stock updates
  // ---------------------------------------------------------------------------

  /// Increases or decreases stock and records it in the history.
  /// Throws [InsufficientStockException] if stock would go below zero.
  /// Returns the updated product.
  Future<Product> adjustStock({
    required String productId,
    required int amount,
    required bool increase,
    String note = '',
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Amount must be greater than zero.');
    }

    final db = await database;
    return db.transaction<Product>((txn) async {
      final rows = await txn.query(
        'products',
        where: 'productId = ?',
        whereArgs: [productId],
        limit: 1,
      );
      if (rows.isEmpty) throw ProductNotFoundException(productId);
      final product = Product.fromMap(rows.first);

      final newQuantity =
          increase ? product.quantity + amount : product.quantity - amount;
      if (newQuantity < 0) {
        throw InsufficientStockException(product.quantity, amount);
      }

      await txn.update(
        'products',
        {'quantity': newQuantity},
        where: 'id = ?',
        whereArgs: [product.id],
      );

      await _log(
        txn,
        StockTransaction(
          productId: product.productId,
          productName: product.name,
          type: increase ? 'INCREASE' : 'DECREASE',
          quantityChange: increase ? amount : -amount,
          quantityBefore: product.quantity,
          quantityAfter: newQuantity,
          note: note,
          createdAt: _now(),
        ),
      );

      return product.copyWith(quantity: newQuantity);
    });
  }

  // ---------------------------------------------------------------------------
  // History and dashboard statistics
  // ---------------------------------------------------------------------------

  Future<List<StockTransaction>> getRecentHistory({int limit = 10}) async {
    final db = await database;
    final rows = await db.query(
      'stock_history',
      orderBy: 'id DESC',
      limit: limit,
    );
    return rows.map(StockTransaction.fromMap).toList();
  }

  Future<List<StockTransaction>> getHistoryForProduct(String productId) async {
    final db = await database;
    final rows = await db.query(
      'stock_history',
      where: 'productId = ?',
      whereArgs: [productId],
      orderBy: 'id DESC',
    );
    return rows.map(StockTransaction.fromMap).toList();
  }

  /// Returns totalProducts, totalQuantity and lowStockCount.
  Future<Map<String, int>> getStats() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        COUNT(*) AS totalProducts,
        COALESCE(SUM(quantity), 0) AS totalQuantity,
        COALESCE(SUM(CASE WHEN quantity <= lowStockThreshold THEN 1 ELSE 0 END), 0) AS lowStockCount
      FROM products
    ''');
    final row = rows.first;
    return {
      'totalProducts': (row['totalProducts'] as num).toInt(),
      'totalQuantity': (row['totalQuantity'] as num).toInt(),
      'lowStockCount': (row['lowStockCount'] as num).toInt(),
    };
  }
}
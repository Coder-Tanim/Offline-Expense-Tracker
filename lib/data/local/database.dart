import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

/// SQLite database helper for offline storage
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'receipt_lens.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Receipts table
    await db.execute('''
      CREATE TABLE receipts (
        id TEXT PRIMARY KEY,
        merchant_name TEXT NOT NULL,
        date INTEGER NOT NULL,
        subtotal REAL NOT NULL,
        tax REAL NOT NULL,
        total REAL NOT NULL,
        payment_method TEXT,
        category TEXT,
        image_path TEXT,
        scanned_at INTEGER NOT NULL,
        confidence INTEGER NOT NULL,
        raw_text TEXT,
        currency TEXT,
        notes TEXT
      )
    ''');

    // Receipt items table
    await db.execute('''
      CREATE TABLE receipt_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        receipt_id TEXT NOT NULL,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        quantity INTEGER,
        category TEXT,
        notes TEXT,
        FOREIGN KEY (receipt_id) REFERENCES receipts (id) ON DELETE CASCADE
      )
    ''');

    // Categories table
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        color_hex TEXT NOT NULL,
        icon_name TEXT NOT NULL,
        keywords TEXT NOT NULL,
        is_default INTEGER DEFAULT 1
      )
    ''');

    // Merchant category mappings (for learning user preferences)
    await db.execute('''
      CREATE TABLE merchant_categories (
        id TEXT PRIMARY KEY,
        merchant_name TEXT NOT NULL,
        category_id TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        usage_count INTEGER DEFAULT 1,
        FOREIGN KEY (category_id) REFERENCES categories (id)
      )
    ''');

    // Duplicate flags table
    await db.execute('''
      CREATE TABLE duplicate_flags (
        id TEXT PRIMARY KEY,
        receipt_id TEXT NOT NULL,
        suspected_duplicate_id TEXT NOT NULL,
        probability TEXT NOT NULL,
        flagged_at INTEGER NOT NULL,
        FOREIGN KEY (receipt_id) REFERENCES receipts (id),
        FOREIGN KEY (suspected_duplicate_id) REFERENCES receipts (id)
      )
    ''');

    // Create indexes for better query performance
    await db.execute('CREATE INDEX idx_receipts_date ON receipts(date)');
    await db.execute('CREATE INDEX idx_receipts_category ON receipts(category)');
    await db.execute('CREATE INDEX idx_receipts_merchant ON receipts(merchant_name)');
    await db.execute('CREATE INDEX idx_receipt_items_receipt_id ON receipt_items(receipt_id)');
    await db.execute('CREATE INDEX idx_merchant_categories_merchant ON merchant_categories(merchant_name)');

    // Insert default categories
    await _insertDefaultCategories(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle database migrations here
    if (oldVersion < newVersion) {
      // Migration logic for future versions
    }
  }

  Future<void> _insertDefaultCategories(Database db) async {
    final defaultCategories = [
      {'id': 'cat_1', 'name': 'Food & Dining', 'color': '#FF6B6B', 'icon': 'restaurant', 'keywords': '["restaurant", "food", "cafe", "coffee", "starbucks", "mcdonald", "pizza", "burger", "sushi", "grocery", "supermarket"]'},
      {'id': 'cat_2', 'name': 'Transportation', 'color': '#4ECDC4', 'icon': 'car', 'keywords': '["gas", "fuel", "shell", "chevron", "bp", "uber", "lyft", "taxi", "parking", "metro", "train", "airline"]'},
      {'id': 'cat_3', 'name': 'Shopping', 'color': '#45B7D1', 'icon': 'shopping_bag', 'keywords': '["amazon", "walmart", "target", "costco", "mall", "store", "clothing", "electronics", "department"]'},
      {'id': 'cat_4', 'name': 'Entertainment', 'color': '#96CEB4', 'icon': 'movie', 'keywords': '["cinema", "movie", "theater", "concert", "netflix", "spotify", "game", "steam", "playstation", "xbox"]'},
      {'id': 'cat_5', 'name': 'Utilities', 'color': '#FFEAA7', 'icon': 'bolt', 'keywords': '["electric", "water", "gas", "internet", "phone", "utility", "bill", "power", "energy"]'},
      {'id': 'cat_6', 'name': 'Healthcare', 'color': '#DDA0DD', 'icon': 'medical_services', 'keywords': '["pharmacy", "hospital", "clinic", "doctor", "medical", "health", "cvs", "walgreens", "medicine"]'},
      {'id': 'cat_7', 'name': 'Travel', 'color': '#F8B500', 'icon': 'flight', 'keywords': '["hotel", "airbnb", "flight", "airline", "rental car", "resort", "vacation", "trip"]'},
      {'id': 'cat_8', 'name': 'Office Supplies', 'color': '#B19CD9', 'icon': 'description', 'keywords': '["staples", "office depot", "paper", "pen", "supply", "stationery", "printer"]'},
      {'id': 'cat_9', 'name': 'Miscellaneous', 'color': '#9CA3AF', 'icon': 'more_horiz', 'keywords': '[]'},
    ];

    for (final cat in defaultCategories) {
      await db.insert('categories', {
        'id': cat['id'],
        'name': cat['name'],
        'color_hex': cat['color'],
        'icon_name': cat['icon'],
        'keywords': cat['keywords'],
        'is_default': 1,
      });
    }
  }

  // ==================== RECEIPTS CRUD ====================

  Future<int> insertReceipt(Map<String, dynamic> receipt) async {
    final db = await database;
    return await db.insert('receipts', receipt);
  }

  Future<int> updateReceipt(Map<String, dynamic> receipt) async {
    final db = await database;
    return await db.update(
      'receipts',
      receipt,
      where: 'id = ?',
      whereArgs: [receipt['id']],
    );
  }

  Future<int> deleteReceipt(String id) async {
    final db = await database;
    // Delete associated items first (or use CASCADE)
    await db.delete('receipt_items', where: 'receipt_id = ?', whereArgs: [id]);
    return await db.delete('receipts', where: 'id = ?', whereArgs: [id]);
  }

  Future<Map<String, dynamic>?> getReceiptById(String id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'receipts',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return maps.first;
    }
    return null;
  }

  Future<List<Map<String, dynamic>>> getAllReceipts({
    String? sortBy,
    bool ascending = false,
    int? limit,
    int? offset,
  }) async {
    final db = await database;
    String orderBy = sortBy != null ? '$sortBy ${ascending ? 'ASC' : 'DESC'}' : 'date DESC';
    
    String query = 'SELECT * FROM receipts ORDER BY $orderBy';
    if (limit != null) {
      query += ' LIMIT $limit';
      if (offset != null) {
        query += ' OFFSET $offset';
      }
    }
    
    return await db.rawQuery(query);
  }

  Future<List<Map<String, dynamic>>> searchReceipts(String query) async {
    final db = await database;
    final searchTerm = '%$query%';
    
    return await db.rawQuery('''
      SELECT DISTINCT r.* 
      FROM receipts r
      LEFT JOIN receipt_items ri ON r.id = ri.receipt_id
      WHERE r.merchant_name LIKE ? 
         OR ri.name LIKE ?
         OR r.total LIKE ?
      ORDER BY r.date DESC
    ''', [searchTerm, searchTerm, searchTerm]);
  }

  Future<List<Map<String, dynamic>>> getReceiptsByDateRange({
    required DateTime startDate,
    required DateTime endDate,
    String? category,
  }) async {
    final db = await database;
    
    String where = 'date >= ? AND date <= ?';
    List<dynamic> whereArgs = [startDate.millisecondsSinceEpoch, endDate.millisecondsSinceEpoch];
    
    if (category != null) {
      where += ' AND category = ?';
      whereArgs.add(category);
    }
    
    return await db.query(
      'receipts',
      where: where,
      whereArgs: whereArgs,
      orderBy: 'date DESC',
    );
  }

  // ==================== RECEIPT ITEMS CRUD ====================

  Future<int> insertReceiptItem(Map<String, dynamic> item) async {
    final db = await database;
    return await db.insert('receipt_items', item);
  }

  Future<int> insertReceiptItems(List<Map<String, dynamic>> items) async {
    final db = await database;
    int count = 0;
    await db.transaction((txn) async {
      for (final item in items) {
        count += await txn.insert('receipt_items', item);
      }
    });
    return count;
  }

  Future<List<Map<String, dynamic>>> getReceiptItems(String receiptId) async {
    final db = await database;
    return await db.query(
      'receipt_items',
      where: 'receipt_id = ?',
      whereArgs: [receiptId],
    );
  }

  Future<int> deleteReceiptItems(String receiptId) async {
    final db = await database;
    return await db.delete(
      'receipt_items',
      where: 'receipt_id = ?',
      whereArgs: [receiptId],
    );
  }

  // ==================== CATEGORIES CRUD ====================

  Future<List<Map<String, dynamic>>> getAllCategories() async {
    final db = await database;
    return await db.query('categories', orderBy: 'name ASC');
  }

  Future<Map<String, dynamic>?> getCategoryById(String id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return maps.first;
    }
    return null;
  }

  Future<int> insertCategory(Map<String, dynamic> category) async {
    final db = await database;
    return await db.insert('categories', category);
  }

  Future<int> updateCategory(Map<String, dynamic> category) async {
    final db = await database;
    return await db.update(
      'categories',
      category,
      where: 'id = ?',
      whereArgs: [category['id']],
    );
  }

  Future<int> deleteCategory(String id) async {
    final db = await database;
    return await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  // ==================== MERCHANT CATEGORY MAPPINGS ====================

  Future<int> upsertMerchantCategoryMapping({
    required String merchantName,
    required String categoryId,
  }) async {
    final db = await database;
    final existing = await db.query(
      'merchant_categories',
      where: 'LOWER(merchant_name) = LOWER(?)',
      whereArgs: [merchantName],
    );

    if (existing.isNotEmpty) {
      final existingId = existing.first['id'] as String;
      final usageCount = (existing.first['usage_count'] as int?) ?? 0;
      return await db.update(
        'merchant_categories',
        {
          'category_id': categoryId,
          'usage_count': usageCount + 1,
        },
        where: 'id = ?',
        whereArgs: [existingId],
      );
    } else {
      final mapping = {
        'id': 'mc_${DateTime.now().millisecondsSinceEpoch}',
        'merchant_name': merchantName,
        'category_id': categoryId,
        'created_at': DateTime.now().millisecondsSinceEpoch,
        'usage_count': 1,
      };
      return await db.insert('merchant_categories', mapping);
    }
  }

  Future<Map<String, dynamic>?> getMerchantCategoryMapping(String merchantName) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'merchant_categories',
      where: 'LOWER(merchant_name) = LOWER(?)',
      whereArgs: [merchantName],
      orderBy: 'usage_count DESC',
      limit: 1,
    );
    if (maps.isNotEmpty) {
      return maps.first;
    }
    return null;
  }

  // ==================== DUPLICATE FLAGS ====================

  Future<int> insertDuplicateFlag(Map<String, dynamic> flag) async {
    final db = await database;
    return await db.insert('duplicate_flags', flag);
  }

  Future<List<Map<String, dynamic>>> getDuplicateFlagsForReceipt(String receiptId) async {
    final db = await database;
    return await db.query(
      'duplicate_flags',
      where: 'receipt_id = ? OR suspected_duplicate_id = ?',
      whereArgs: [receiptId, receiptId],
    );
  }

  // ==================== ANALYTICS QUERIES ====================

  Future<double> getTotalSpendingByDateRange({
    required DateTime startDate,
    required DateTime endDate,
    String? category,
  }) async {
    final db = await database;
    
    String where = 'date >= ? AND date <= ?';
    List<dynamic> whereArgs = [startDate.millisecondsSinceEpoch, endDate.millisecondsSinceEpoch];
    
    if (category != null) {
      where += ' AND category = ?';
      whereArgs.add(category);
    }
    
    final result = await db.rawQuery('''
      SELECT COALESCE(SUM(total), 0) as total
      FROM receipts
      WHERE $where
    ''', whereArgs);
    
    if (result.isNotEmpty) {
      return result.first['total'] as double? ?? 0.0;
    }
    return 0.0;
  }

  Future<Map<String, double>> getSpendingByCategory({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final db = await database;
    
    final result = await db.rawQuery('''
      SELECT category, SUM(total) as total
      FROM receipts
      WHERE date >= ? AND date <= ?
      GROUP BY category
    ''', [startDate.millisecondsSinceEpoch, endDate.millisecondsSinceEpoch]);
    
    Map<String, double> spendingMap = {};
    for (final row in result) {
      final category = row['category'] as String? ?? 'Uncategorized';
      final total = row['total'] as double? ?? 0.0;
      spendingMap[category] = total;
    }
    
    return spendingMap;
  }

  Future<List<Map<String, dynamic>>> getMonthlySpending({
    required int months,
  }) async {
    final db = await database;
    final now = DateTime.now();
    final startDate = DateTime(now.year, now.month - months + 1, 1);
    
    return await db.rawQuery('''
      SELECT 
        strftime('%Y-%m', date / 1000, 'unixepoch') as month,
        SUM(total) as total,
        COUNT(*) as count
      FROM receipts
      WHERE date >= ?
      GROUP BY month
      ORDER BY month ASC
    ''', [startDate.millisecondsSinceEpoch]);
  }

  // ==================== DATABASE UTILITIES ====================

  Future<void> close() async {
    final db = await database;
    db.close();
  }

  Future<String> getDatabasePath() async {
    final dbPath = await getDatabasesPath();
    return join(dbPath, 'receipt_lens.db');
  }

  Future<void> backupDatabase(String destinationPath) async {
    final dbPath = await getDatabasePath();
    // Copy database file to destination
    // This would be implemented with dart:io File.copy
  }
}

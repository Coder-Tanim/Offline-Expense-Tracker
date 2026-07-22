import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/database.dart';
import '../../../data/models/receipt.dart';

/// Repository for receipt operations with Riverpod
class ReceiptRepository {
  final DatabaseHelper _db = DatabaseHelper.instance;

  /// Save a receipt with its items
  Future<String> saveReceipt(Receipt receipt) async {
    await _db.transaction((txn) async {
      // Insert receipt
      final receiptMap = {
        'id': receipt.id,
        'merchant_name': receipt.merchantName,
        'date': receipt.date.millisecondsSinceEpoch,
        'subtotal': receipt.subtotal,
        'tax': receipt.tax,
        'total': receipt.total,
        'payment_method': receipt.paymentMethod,
        'category': receipt.category,
        'image_path': receipt.imagePath,
        'scanned_at': receipt.scannedAt.millisecondsSinceEpoch,
        'confidence': receipt.confidenceScore,
        'raw_text': receipt.rawText,
        'currency': receipt.currency,
        'notes': receipt.notes,
      };
      
      await txn.insert('receipts', receiptMap);
      
      // Insert items
      for (final item in receipt.items) {
        await txn.insert('receipt_items', {
          'receipt_id': receipt.id,
          'name': item.name,
          'price': item.price,
          'quantity': item.quantity,
          'category': item.category,
          'notes': item.notes,
        });
      }
    });
    
    return receipt.id;
  }

  /// Update an existing receipt
  Future<void> updateReceipt(Receipt receipt) async {
    await _db.transaction((txn) async {
      // Update receipt
      final receiptMap = {
        'id': receipt.id,
        'merchant_name': receipt.merchantName,
        'date': receipt.date.millisecondsSinceEpoch,
        'subtotal': receipt.subtotal,
        'tax': receipt.tax,
        'total': receipt.total,
        'payment_method': receipt.paymentMethod,
        'category': receipt.category,
        'image_path': receipt.imagePath,
        'scanned_at': receipt.scannedAt.millisecondsSinceEpoch,
        'confidence': receipt.confidenceScore,
        'raw_text': receipt.rawText,
        'currency': receipt.currency,
        'notes': receipt.notes,
      };
      
      await txn.update(
        'receipts',
        receiptMap,
        where: 'id = ?',
        whereArgs: [receipt.id],
      );
      
      // Delete old items and insert new ones
      await txn.delete('receipt_items', where: 'receipt_id = ?', whereArgs: [receipt.id]);
      
      for (final item in receipt.items) {
        await txn.insert('receipt_items', {
          'receipt_id': receipt.id,
          'name': item.name,
          'price': item.price,
          'quantity': item.quantity,
          'category': item.category,
          'notes': item.notes,
        });
      }
    });
  }

  /// Delete a receipt
  Future<void> deleteReceipt(String id) async {
    await _db.deleteReceipt(id);
  }

  /// Get a receipt by ID with its items
  Future<Receipt?> getReceiptById(String id) async {
    final receiptMap = await _db.getReceiptById(id);
    if (receiptMap == null) return null;
    
    final itemsMap = await _db.getReceiptItems(id);
    final items = itemsMap.map((item) => ReceiptItem(
      name: item['name'] as String,
      price: item['price'] as double,
      quantity: item['quantity'] as int?,
      category: item['category'] as String?,
      notes: item['notes'] as String?,
    )).toList();
    
    return Receipt(
      id: receiptMap['id'] as String,
      merchantName: receiptMap['merchant_name'] as String,
      date: DateTime.fromMillisecondsSinceEpoch(receiptMap['date'] as int),
      items: items,
      subtotal: receiptMap['subtotal'] as double,
      tax: receiptMap['tax'] as double,
      total: receiptMap['total'] as double,
      paymentMethod: receiptMap['payment_method'] as String?,
      category: receiptMap['category'] as String?,
      scannedAt: DateTime.fromMillisecondsSinceEpoch(receiptMap['scanned_at'] as int),
      imagePath: receiptMap['image_path'] as String?,
      confidenceScore: receiptMap['confidence'] as int,
      rawText: receiptMap['raw_text'] as String?,
      currency: receiptMap['currency'] as String?,
      notes: receiptMap['notes'] as String?,
    );
  }

  /// Get all receipts
  Future<List<Receipt>> getAllReceipts({
    int? limit,
    int? offset,
  }) async {
    final receiptMaps = await _db.getAllReceipts(
      sortBy: 'date',
      ascending: false,
      limit: limit,
      offset: offset,
    );
    
    final receipts = <Receipt>[];
    for (final map in receiptMaps) {
      final receipt = await _mapToReceipt(map);
      if (receipt != null) {
        receipts.add(receipt);
      }
    }
    
    return receipts;
  }

  /// Search receipts by query
  Future<List<Receipt>> searchReceipts(String query) async {
    final receiptMaps = await _db.searchReceipts(query);
    
    final receipts = <Receipt>[];
    for (final map in receiptMaps) {
      final receipt = await _mapToReceipt(map);
      if (receipt != null) {
        receipts.add(receipt);
      }
    }
    
    return receipts;
  }

  /// Get receipts by date range
  Future<List<Receipt>> getReceiptsByDateRange({
    required DateTime startDate,
    required DateTime endDate,
    String? category,
  }) async {
    final receiptMaps = await _db.getReceiptsByDateRange(
      startDate: startDate,
      endDate: endDate,
      category: category,
    );
    
    final receipts = <Receipt>[];
    for (final map in receiptMaps) {
      final receipt = await _mapToReceipt(map);
      if (receipt != null) {
        receipts.add(receipt);
      }
    }
    
    return receipts;
  }

  /// Get recent receipts
  Future<List<Receipt>> getRecentReceipts({int limit = 10}) async {
    return getAllReceipts(limit: limit);
  }

  /// Get receipts from last 30 days (for duplicate detection)
  Future<List<Receipt>> getReceiptsLast30Days() async {
    final now = DateTime.now();
    final thirtyDaysAgo = now.subtract(const Duration(days: 30));
    return getReceiptsByDateRange(
      startDate: thirtyDaysAgo,
      endDate: now,
    );
  }

  /// Get monthly spending total
  Future<double> getMonthlySpendingTotal() async {
    final now = DateTime.now();
    final firstDayOfMonth = DateTime(now.year, now.month, 1);
    return _db.getTotalSpendingByDateRange(
      startDate: firstDayOfMonth,
      endDate: now,
    );
  }

  /// Get spending by category for date range
  Future<Map<String, double>> getSpendingByCategory({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    return _db.getSpendingByCategory(
      startDate: startDate,
      endDate: endDate,
    );
  }

  /// Get monthly spending data for charts
  Future<List<Map<String, dynamic>>> getMonthlySpendingData({
    int months = 6,
  }) async {
    return _db.getMonthlySpending(months: months);
  }

  /// Compare with last month's spending
  Future<Map<String, dynamic>> compareWithLastMonth() async {
    final now = DateTime.now();
    final thisMonthStart = DateTime(now.year, now.month, 1);
    final lastMonthEnd = thisMonthStart.subtract(const Duration(days: 1));
    final lastMonthStart = DateTime(lastMonthEnd.year, lastMonthEnd.month, 1);
    
    final thisMonthTotal = await _db.getTotalSpendingByDateRange(
      startDate: thisMonthStart,
      endDate: now,
    );
    
    final lastMonthTotal = await _db.getTotalSpendingByDateRange(
      startDate: lastMonthStart,
      endDate: lastMonthEnd,
    );
    
    double percentChange = 0;
    if (lastMonthTotal > 0) {
      percentChange = ((thisMonthTotal - lastMonthTotal) / lastMonthTotal) * 100;
    }
    
    return {
      'thisMonth': thisMonthTotal,
      'lastMonth': lastMonthTotal,
      'percentChange': percentChange,
    };
  }

  Future<Receipt?> _mapToReceipt(Map<String, dynamic> map) async {
    try {
      final itemsMap = await _db.getReceiptItems(map['id'] as String);
      final items = itemsMap.map((item) => ReceiptItem(
        name: item['name'] as String,
        price: item['price'] as double,
        quantity: item['quantity'] as int?,
        category: item['category'] as String?,
        notes: item['notes'] as String?,
      )).toList();
      
      return Receipt(
        id: map['id'] as String,
        merchantName: map['merchant_name'] as String,
        date: DateTime.fromMillisecondsSinceEpoch(map['date'] as int),
        items: items,
        subtotal: map['subtotal'] as double,
        tax: map['tax'] as double,
        total: map['total'] as double,
        paymentMethod: map['payment_method'] as String?,
        category: map['category'] as String?,
        scannedAt: DateTime.fromMillisecondsSinceEpoch(map['scanned_at'] as int),
        imagePath: map['image_path'] as String?,
        confidenceScore: map['confidence'] as int,
        rawText: map['raw_text'] as String?,
        currency: map['currency'] as String?,
        notes: map['notes'] as String?,
      );
    } catch (e) {
      return null;
    }
  }
}

final receiptRepositoryProvider = Provider<ReceiptRepository>((ref) {
  return ReceiptRepository();
});

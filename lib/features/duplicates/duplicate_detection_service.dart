import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/receipt.dart';
import '../../../data/local/database.dart';

/// Service for detecting duplicate receipts
class DuplicateDetectionService {
  final DatabaseHelper _db = DatabaseHelper.instance;

  /// Check if a receipt is a duplicate of any existing receipt
  Future<DuplicateCheckResult> checkForDuplicates({
    required String merchantName,
    required double total,
    required DateTime date,
    List<ReceiptItem>? items,
  }) async {
    final recentReceipts = await _getRecentReceipts();
    
    if (recentReceipts.isEmpty) {
      return const DuplicateCheckResult(
        isDuplicate: false,
        probability: DuplicateProbability.low,
        matchReasons: [],
      );
    }
    
    final normalizedMerchant = _normalizeMerchantName(merchantName);
    final now = date;
    
    for (final existing in recentReceipts) {
      final existingNormalizedMerchant = _normalizeMerchantName(existing.merchantName);
      
      // Check merchant name similarity
      final merchantMatch = _merchantsMatch(normalizedMerchant, existingNormalizedMerchant);
      
      // Check amount match (within $0.01)
      final amountMatch = (existing.total - total).abs() <= 0.01;
      
      // Check time proximity
      final existingDate = existing.date;
      final timeDiff = now.difference(existingDate).abs();
      
      final withinOneHour = timeDiff <= const Duration(hours: 1);
      final sameDay = existingDate.year == now.year && 
                      existingDate.month == now.month && 
                      existingDate.day == now.day;
      
      // Calculate match reasons and probability
      final matchReasons = <String>[];
      
      if (merchantMatch && amountMatch && withinOneHour) {
        // HIGH probability duplicate
        return const DuplicateCheckResult(
          isDuplicate: true,
          probability: DuplicateProbability.high,
          matchingReceiptId: null,
          matchReasons: [
            'Same merchant',
            'Same amount',
            'Within 1 hour of existing receipt',
          ],
        );
      }
      
      if (merchantMatch && amountMatch && sameDay) {
        // MEDIUM probability duplicate
        return const DuplicateCheckResult(
          isDuplicate: true,
          probability: DuplicateProbability.medium,
          matchingReceiptId: null,
          matchReasons: [
            'Same merchant',
            'Same amount',
            'Same day as existing receipt',
          ],
        );
      }
      
      if (merchantMatch && amountMatch) {
        // Potential duplicate - check items if available
        if (items != null && existing.items.isNotEmpty) {
          final itemSimilarity = _calculateItemSimilarity(items, existing.items);
          if (itemSimilarity >= 0.8) {
            return DuplicateCheckResult(
              isDuplicate: true,
              probability: DuplicateProbability.low,
              matchingReceiptId: existing.id,
              matchReasons: [
                'Same merchant',
                'Same amount',
                '${(itemSimilarity * 100).round()}% similar items',
              ],
            );
          }
        }
        
        // Just merchant + amount match without item comparison
        return const DuplicateCheckResult(
          isDuplicate: true,
          probability: DuplicateProbability.low,
          matchingReceiptId: null,
          matchReasons: [
            'Same merchant',
            'Same amount',
          ],
        );
      }
    }
    
    return const DuplicateCheckResult(
      isDuplicate: false,
      probability: DuplicateProbability.low,
      matchReasons: [],
    );
  }

  /// Get receipts from the last 30 days
  Future<List<Receipt>> _getRecentReceipts() async {
    final now = DateTime.now();
    final thirtyDaysAgo = now.subtract(const Duration(days: 30));
    
    final receiptMaps = await _db.getReceiptsByDateRange(
      startDate: thirtyDaysAgo,
      endDate: now,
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

  /// Normalize merchant name for comparison
  String _normalizeMerchantName(String name) {
    return name
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^\w\s]'), '') // Remove special characters
        .replaceAll(RegExp(r'\s+'), ' ') // Normalize whitespace
        .replaceAll(RegExp(r'\b(inc|llc|ltd|co|corp|the)\b'), '') // Remove common suffixes
        .trim();
  }

  /// Check if two merchant names match
  bool _merchantsMatch(String name1, String name2) {
    if (name1 == name2) return true;
    
    // Check if one contains the other
    if (name1.contains(name2) || name2.contains(name1)) {
      return true;
    }
    
    // Levenshtein distance for fuzzy matching
    final distance = _levenshteinDistance(name1, name2);
    final maxLength = name1.length > name2.length ? name1.length : name2.length;
    
    // Consider it a match if similarity is high enough
    if (maxLength > 0) {
      final similarity = 1 - (distance / maxLength);
      return similarity >= 0.85;
    }
    
    return false;
  }

  /// Calculate Levenshtein distance between two strings
  int _levenshteinDistance(String s1, String s2) {
    if (s1.isEmpty) return s2.length;
    if (s2.isEmpty) return s1.length;
    
    final matrix = List.generate(
      s2.length + 1,
      (i) => List.filled(s1.length + 1, 0),
    );
    
    for (var i = 0; i <= s1.length; i++) {
      matrix[0][i] = i;
    }
    for (var j = 0; j <= s2.length; j++) {
      matrix[j][0] = j;
    }
    
    for (var j = 1; j <= s2.length; j++) {
      for (var i = 1; i <= s1.length; i++) {
        final cost = s1[i - 1] == s2[j - 1] ? 0 : 1;
        matrix[j][i] = [
          matrix[j][i - 1] + 1, // deletion
          matrix[j - 1][i] + 1, // insertion
          matrix[j - 1][i - 1] + cost, // substitution
        ].reduce((a, b) => a < b ? a : b);
        
        // Damerau-Levenshtein: transposition
        if (i > 1 && j > 1 && 
            s1[i - 1] == s2[j - 2] && 
            s1[i - 2] == s2[j - 1]) {
          matrix[j][i] = min(matrix[j][i], matrix[j - 2][i - 2] + cost);
        }
      }
    }
    
    return matrix[s2.length][s1.length];
  }

  int min(int a, int b) => a < b ? a : b;

  /// Calculate similarity between two item lists
  double _calculateItemSimilarity(List<ReceiptItem> items1, List<ReceiptItem> items2) {
    if (items1.isEmpty && items2.isEmpty) return 1.0;
    if (items1.isEmpty || items2.isEmpty) return 0.0;
    
    int matches = 0;
    int totalItems = items1.length + items2.length;
    
    for (final item1 in items1) {
      for (final item2 in items2) {
        final nameSimilarity = _itemNameSimilarity(item1.name, item2.name);
        final priceMatch = (item1.price - item2.price).abs() <= 0.01;
        
        if (nameSimilarity >= 0.8 && priceMatch) {
          matches++;
          break;
        }
      }
    }
    
    return matches > 0 ? (matches * 2) / totalItems : 0.0;
  }

  /// Calculate similarity between two item names
  double _itemNameSimilarity(String name1, String name2) {
    final normalized1 = name1.toLowerCase().trim();
    final normalized2 = name2.toLowerCase().trim();
    
    if (normalized1 == normalized2) return 1.0;
    
    // Check if one contains the other
    if (normalized1.contains(normalized2) || normalized2.contains(normalized1)) {
      return 0.9;
    }
    
    // Use Levenshtein distance
    final distance = _levenshteinDistance(normalized1, normalized2);
    final maxLength = normalized1.length > normalized2.length ? normalized1.length : normalized2.length;
    
    if (maxLength == 0) return 1.0;
    
    return 1 - (distance / maxLength);
  }

  /// Save a duplicate flag to the database
  Future<void> flagDuplicate({
    required String receiptId,
    required String suspectedDuplicateId,
    required DuplicateProbability probability,
  }) async {
    final flag = {
      'id': 'df_${DateTime.now().millisecondsSinceEpoch}',
      'receipt_id': receiptId,
      'suspected_duplicate_id': suspectedDuplicateId,
      'probability': probability.name,
      'flagged_at': DateTime.now().millisecondsSinceEpoch,
    };
    
    await _db.insertDuplicateFlag(flag);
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

final duplicateDetectionServiceProvider = Provider<DuplicateDetectionService>((ref) {
  return DuplicateDetectionService();
});

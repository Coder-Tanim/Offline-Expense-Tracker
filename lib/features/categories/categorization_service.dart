import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/receipt.dart';
import '../../../data/local/database.dart';

/// Service for auto-categorizing receipts based on merchant and items
class CategorizationService {
  final DatabaseHelper _db = DatabaseHelper.instance;

  /// Auto-categorize a receipt based on merchant name and items
  Future<String?> categorizeReceipt({
    required String merchantName,
    List<ReceiptItem>? items,
  }) async {
    // First, check if user has manually categorized this merchant before
    final userMapping = await _getMerchantCategoryMapping(merchantName);
    if (userMapping != null) {
      return userMapping['category_id'] as String?;
    }
    
    // Try to categorize by merchant keywords
    final categoryByMerchant = await _categorizeByMerchant(merchantName);
    if (categoryByMerchant != null) {
      return categoryByMerchant;
    }
    
    // Fallback: categorize by items
    if (items != null && items.isNotEmpty) {
      final categoryByItems = _categorizeByItems(items);
      if (categoryByItems != null) {
        return categoryByItems;
      }
    }
    
    // Default to Miscellaneous
    return 'cat_9'; // Miscellaneous category ID
  }

  /// Get user's manual merchant-to-category mapping
  Future<Map<String, dynamic>?> _getMerchantCategoryMapping(String merchantName) async {
    return _db.getMerchantCategoryMapping(merchantName);
  }

  /// Categorize by matching merchant name against category keywords
  Future<String?> _categorizeByMerchant(String merchantName) async {
    final categories = await _db.getAllCategories();
    final normalizedMerchant = merchantName.toLowerCase();
    
    for (final category in categories) {
      final keywordsStr = category['keywords'] as String;
      List<String> keywords;
      
      try {
        keywords = (keywordsStr as String).contains('[') 
            ? List<String>.from((keywordsStr as dynamic))
            : [];
      } catch (e) {
        keywords = [];
      }
      
      for (final keyword in keywords) {
        if (normalizedMerchant.contains(keyword.toLowerCase())) {
          return category['id'] as String;
        }
      }
    }
    
    return null;
  }

  /// Categorize by analyzing receipt items
  String? _categorizeByItems(List<ReceiptItem> items) {
    // Count category mentions in item names
    final categoryScores = <String, int>{};
    
    final categoryKeywords = {
      'cat_1': ['food', 'meal', 'lunch', 'dinner', 'breakfast', 'coffee', 'burger', 'pizza', 'sushi', 'grocery'],
      'cat_2': ['gas', 'fuel', 'parking', 'uber', 'lyft', 'taxi', 'metro', 'train'],
      'cat_3': ['shirt', 'pants', 'shoes', 'electronics', 'phone', 'laptop', 'clothing', 'store'],
      'cat_4': ['movie', 'ticket', 'concert', 'game', 'netflix', 'spotify', 'entertainment'],
      'cat_5': ['electric', 'water', 'internet', 'phone bill', 'utility', 'power'],
      'cat_6': ['medicine', 'prescription', 'doctor', 'hospital', 'pharmacy', 'health'],
      'cat_7': ['hotel', 'flight', 'airline', 'resort', 'vacation', 'trip'],
      'cat_8': ['paper', 'pen', 'printer', 'office', 'supply', 'staples'],
    };
    
    for (final item in items) {
      final itemName = item.name.toLowerCase();
      
      for (final entry in categoryKeywords.entries) {
        for (final keyword in entry.value) {
          if (itemName.contains(keyword)) {
            categoryScores[entry.key] = (categoryScores[entry.key] ?? 0) + 1;
            break;
          }
        }
      }
    }
    
    if (categoryScores.isEmpty) return null;
    
    // Return category with highest score
    final bestCategory = categoryScores.entries.reduce(
      (a, b) => a.value > b.value ? a : b
    );
    
    return bestCategory.key;
  }

  /// Save user's category preference for a merchant
  Future<void> saveMerchantCategoryPreference({
    required String merchantName,
    required String categoryId,
  }) async {
    await _db.upsertMerchantCategoryMapping(
      merchantName: merchantName,
      categoryId: categoryId,
    );
  }

  /// Get all available categories
  Future<List<Category>> getAllCategories() async {
    final categoryMaps = await _db.getAllCategories();
    return categoryMaps.map((map) {
      List<String> keywords;
      try {
        final keywordsStr = map['keywords'] as String;
        keywords = keywordsStr.contains('[') 
            ? List<String>.from(keywordsStr)
            : [];
      } catch (e) {
        keywords = [];
      }
      
      return Category(
        id: map['id'] as String,
        name: map['name'] as String,
        colorHex: map['color_hex'] as String,
        iconName: map['icon_name'] as String,
        keywords: keywords,
        isDefault: (map['is_default'] as int?) == 1,
      );
    }).toList();
  }

  /// Get a specific category by ID
  Future<Category?> getCategoryById(String id) async {
    final categoryMap = await _db.getCategoryById(id);
    if (categoryMap == null) return null;
    
    List<String> keywords;
    try {
      final keywordsStr = categoryMap['keywords'] as String;
      keywords = keywordsStr.contains('[') 
          ? List<String>.from(keywordsStr)
          : [];
    } catch (e) {
      keywords = [];
    }
    
    return Category(
      id: categoryMap['id'] as String,
      name: categoryMap['name'] as String,
      colorHex: categoryMap['color_hex'] as String,
      iconName: categoryMap['icon_name'] as String,
      keywords: keywords,
      isDefault: (categoryMap['is_default'] as int?) == 1,
    );
  }

  /// Add a new custom category
  Future<String> addCategory(Category category) async {
    final categoryMap = {
      'id': category.id,
      'name': category.name,
      'color_hex': category.colorHex,
      'icon_name': category.iconName,
      'keywords': category.keywords.toString(),
      'is_default': 0,
    };
    
    await _db.insertCategory(categoryMap);
    return category.id;
  }

  /// Update an existing category
  Future<void> updateCategory(Category category) async {
    final categoryMap = {
      'id': category.id,
      'name': category.name,
      'color_hex': category.colorHex,
      'icon_name': category.iconName,
      'keywords': category.keywords.toString(),
    };
    
    await _db.updateCategory(categoryMap);
  }

  /// Delete a category (only if not default)
  Future<bool> deleteCategory(String id) async {
    final category = await getCategoryById(id);
    if (category == null || category.isDefault) {
      return false; // Cannot delete default categories
    }
    
    await _db.deleteCategory(id);
    return true;
  }
}

final categorizationServiceProvider = Provider<CategorizationService>((ref) {
  return CategorizationService();
});

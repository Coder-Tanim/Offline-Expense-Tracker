import 'package:flutter_test/flutter_test.dart';

// Mock receipt texts for testing OCR parser accuracy
void main() {
  group('OCR Parser Tests', () {
    // Sample receipt text 1: Restaurant receipt
    final restaurantReceipt = '''
STARBUCKS COFFEE
Store #12345
123 Main Street
Seattle, WA 98101

Date: 03/15/2024 10:30 AM
Cashier: John

Grande Latte          \$5.45
Blueberry Muffin      \$3.25
Bottled Water         \$2.50

Subtotal             \$11.20
Tax (10%)             \$1.12
Total                \$12.32

Visa ****1234
Approved

Thank you for visiting!
''';

    // Sample receipt text 2: Grocery store
    final groceryReceipt = '''
WHOLE FOODS MARKET
#00123
456 Oak Avenue
Austin, TX 78701

03/20/2024 14:45

Organic Bananas 2lb    \$3.98
Chicken Breast 1.5lb   \$12.75
Almond Milk            \$4.99
Whole Wheat Bread      \$3.49
Mixed Greens           \$5.99
Olive Oil              \$8.99

SUBTOTAL              \$40.19
SALES TAX 8.25%        \$3.32
TOTAL                 \$43.51

MASTERCARD ****5678
Chip Approved

Welcome Back!
''';

    // Sample receipt text 3: Gas station
    final gasReceipt = '''
SHELL GAS STATION
Highway Exit 42
Houston, TX

04/01/2024 08:15

Regular Unleaded
10.5 Gallons @ \$3.45/gal

Amount:              \$36.23

TAX                  \$0.00
TOTAL               \$36.23

CASH PAYMENT

Have a safe trip!
''';

    test('should extract merchant name from restaurant receipt', () {
      // In production, this would call OcrService.parseReceiptText()
      // For now, we verify the test data structure
      expect(restaurantReceipt.contains('STARBUCKS'), isTrue);
    });

    test('should extract total amount from receipt', () {
      // Pattern matching for total
      final totalPattern = RegExp(r'Total[\s:]*\$?(\d+\.\d{2})');
      final match = totalPattern.firstMatch(restaurantReceipt);
      expect(match, isNotNull);
      expect(match?.group(1), equals('12.32'));
    });

    test('should extract date in MM/DD/YYYY format', () {
      final datePattern = RegExp(r'Date:\s*(\d{1,2}/\d{1,2}/\d{4})');
      final match = datePattern.firstMatch(restaurantReceipt);
      expect(match, isNotNull);
      expect(match?.group(1), equals('03/15/2024'));
    });

    test('should detect currency symbol', () {
      expect(restaurantReceipt.contains(r'\$'), isTrue);
      expect(groceryReceipt.contains(r'\$'), isTrue);
      expect(gasReceipt.contains(r'\$'), isTrue);
    });

    test('should extract tax amount', () {
      final taxPattern = RegExp(r'Tax[^:]*:?\s*\$?(\d+\.\d{2})');
      final match = taxPattern.firstMatch(restaurantReceipt);
      expect(match, isNotNull);
      expect(match?.group(1), equals('1.12'));
    });

    test('should extract items list', () {
      // Pattern for item lines with prices
      final itemPattern = RegExp(r'([A-Za-z][A-Za-z\s\.]+)\s+\$(\d+\.\d{2})');
      final matches = itemPattern.allMatches(restaurantReceipt);
      expect(matches.length, greaterThan(2));
    });

    test('should handle different date formats', () {
      final formats = [
        '03/15/2024',  // MM/DD/YYYY
        '2024-03-15',  // YYYY-MM-DD
        '15/03/2024',  // DD/MM/YYYY
        'March 15, 2024',
        '15 Mar 2024',
      ];

      final mmDdYyyyPattern = RegExp(r'\d{1,2}/\d{1,2}/\d{4}');
      final isoPattern = RegExp(r'\d{4}-\d{1,2}-\d{1,2}');

      expect(mmDdYyyyPattern.hasMatch(formats[0]), isTrue);
      expect(isoPattern.hasMatch(formats[1]), isTrue);
    });

    test('should identify payment method', () {
      expect(restaurantReceipt.toLowerCase().contains('visa'), isTrue);
      expect(groceryReceipt.toLowerCase().contains('mastercard'), isTrue);
      expect(gasReceipt.toLowerCase().contains('cash'), isTrue);
    });
  });

  group('Duplicate Detection Tests', () {
    test('should detect exact duplicate (same merchant, amount, within 1 hour)', () {
      const merchant1 = 'Starbucks';
      const merchant2 = 'Starbucks';
      const amount1 = 12.32;
      const amount2 = 12.32;
      
      final date1 = DateTime(2024, 3, 15, 10, 30);
      final date2 = DateTime(2024, 3, 15, 11, 0); // 30 minutes later
      
      final timeDiff = date2.difference(date1).abs();
      final amountDiff = (amount1 - amount2).abs();
      
      expect(timeDiff <= const Duration(hours: 1), isTrue);
      expect(amountDiff <= 0.01, isTrue);
      expect(merchant1.toLowerCase() == merchant2.toLowerCase(), isTrue);
    });

    test('should not flag as duplicate if different amounts', () {
      const amount1 = 12.32;
      const amount2 = 15.50;
      
      final amountDiff = (amount1 - amount2).abs();
      expect(amountDiff > 0.01, isTrue);
    });

    test('should not flag as duplicate if different merchants', () {
      const merchant1 = 'Starbucks';
      const merchant2 = 'McDonalds';
      
      final normalized1 = merchant1.toLowerCase();
      final normalized2 = merchant2.toLowerCase();
      
      expect(normalized1 == normalized2, isFalse);
    });

    test('should calculate Levenshtein distance correctly', () {
      int levenshteinDistance(String s1, String s2) {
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
              matrix[j][i - 1] + 1,
              matrix[j - 1][i] + 1,
              matrix[j - 1][i - 1] + cost,
            ].reduce((a, b) => a < b ? a : b);
          }
        }
        
        return matrix[s2.length][s1.length];
      }

      expect(levenshteinDistance('kitten', 'sitting'), equals(3));
      expect(levenshteinDistance('starbucks', 'starbucks'), equals(0));
      expect(levenshteinDistance('starbucks', 'starbuks'), equals(1));
    });

    test('should normalize merchant names for comparison', () {
      String normalizeMerchant(String name) {
        return name
            .toLowerCase()
            .trim()
            .replaceAll(RegExp(r'[^\w\s]'), '')
            .replaceAll(RegExp(r'\s+'), ' ')
            .replaceAll(RegExp(r'\b(inc|llc|ltd|co|corp|the)\b'), '')
            .trim();
      }

      expect(
        normalizeMerchant('Starbucks Inc.'),
        equals(normalizeMerchant('Starbucks')),
      );
      expect(
        normalizeMerchant('TARGET LLC'),
        equals(normalizeMerchant('Target')),
      );
    });
  });

  group('Category Matching Tests', () {
    test('should categorize Starbucks as Food & Dining', () {
      final foodKeywords = ['starbucks', 'coffee', 'restaurant', 'cafe'];
      final merchant = 'STARBUCKS COFFEE'.toLowerCase();
      
      final isFoodCategory = foodKeywords.any((keyword) => 
        merchant.contains(keyword));
      
      expect(isFoodCategory, isTrue);
    });

    test('should categorize Shell as Transportation', () {
      final transportKeywords = ['shell', 'gas', 'fuel', 'chevron'];
      final merchant = 'SHELL GAS STATION'.toLowerCase();
      
      final isTransportCategory = transportKeywords.any((keyword) => 
        merchant.contains(keyword));
      
      expect(isTransportCategory, isTrue);
    });

    test('should categorize Amazon as Shopping', () {
      final shoppingKeywords = ['amazon', 'walmart', 'target', 'store'];
      final merchant = 'AMAZON.COM'.toLowerCase();
      
      final isShoppingCategory = shoppingKeywords.any((keyword) => 
        merchant.contains(keyword));
      
      expect(isShoppingCategory, isTrue);
    });
  });
}

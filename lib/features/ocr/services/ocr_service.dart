import 'dart:io';
import 'dart:math' as math;

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../../data/models/receipt.dart';

/// On-device OCR service using Google ML Kit Text Recognition
class OcrService {
  final TextRecognizer _textRecognizer = TextRecognizer();

  /// Process an image file and extract text
  Future<OcrResult> processImage(File imageFile) async {
    try {
      final inputImage = InputImage.fromFile(imageFile);
      final recognizedText = await _textRecognizer.processImage(inputImage);
      
      final textBlocks = <TextBlock>[];
      final rawTextBuffer = StringBuffer();
      
      for (final block in recognizedText.blocks) {
        final lines = <TextLine>[];
        
        for (final line in block.lines) {
          final elements = <TextElement>[];
          
          for (final element in line.elements) {
            elements.add(TextElement(
              text: element.text,
              boundingBox: element.boundingBox,
              confidence: element.confidence,
            ));
          }
          
          lines.add(TextLine(
            text: line.text,
            elements: elements,
            boundingBox: line.boundingBox,
            confidence: line.confidence,
          ));
          
          rawTextBuffer.writeln(line.text);
        }
        
        textBlocks.add(TextBlock(
          text: block.text,
          lines: lines,
          boundingBox: block.boundingBox,
          confidence: block.confidence,
        ));
      }
      
      return OcrResult(
        rawText: rawTextBuffer.toString().trim(),
        textBlocks: textBlocks,
        processedAt: DateTime.now(),
      );
    } catch (e) {
      return OcrResult(
        rawText: '',
        textBlocks: [],
        processedAt: DateTime.now(),
        errorMessage: e.toString(),
      );
    }
  }

  /// Parse raw OCR text into structured receipt data
  ParsedReceiptData parseReceiptText(String rawText) {
    final lines = rawText.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    
    String? merchantName;
    DateTime? date;
    final items = <ParsedItem>[];
    double? subtotal;
    double? tax;
    double? total;
    String? paymentMethod;
    String? currency;
    
    final fieldConfidence = <String, double>{};
    
    // Detect currency first
    currency = _detectCurrency(rawText);
    
    // Extract merchant name (usually at top, largest text, or after "welcome to")
    final merchantResult = _extractMerchant(lines);
    merchantName = merchantResult['name'];
    fieldConfidence['merchant'] = merchantResult['confidence'] ?? 0.5;
    
    // Extract date
    final dateResult = _extractDate(lines);
    date = dateResult['date'];
    fieldConfidence['date'] = dateResult['confidence'] ?? 0.5;
    
    // Extract items, subtotal, tax, total
    final financialResult = _extractFinancialData(lines, currency);
    items.addAll(financialResult['items'] as List<ParsedItem>);
    subtotal = financialResult['subtotal'];
    tax = financialResult['tax'];
    total = financialResult['total'];
    fieldConfidence['total'] = financialResult['totalConfidence'] ?? 0.5;
    fieldConfidence['items'] = financialResult['itemsConfidence'] ?? 0.5;
    
    // Extract payment method
    final paymentResult = _extractPaymentMethod(lines);
    paymentMethod = paymentResult['method'];
    fieldConfidence['payment'] = paymentResult['confidence'] ?? 0.5;
    
    // Calculate overall confidence score
    final confidenceScore = _calculateOverallConfidence(fieldConfidence);
    
    return ParsedReceiptData(
      merchantName: merchantName,
      date: date,
      items: items,
      subtotal: subtotal,
      tax: tax,
      total: total,
      paymentMethod: paymentMethod,
      currency: currency,
      confidenceScore: confidenceScore,
      fieldConfidence: fieldConfidence,
    );
  }

  String? _detectCurrency(String text) {
    // Check for currency symbols
    if (text.contains(r'$')) return 'USD';
    if (text.contains('€')) return 'EUR';
    if (text.contains('£')) return 'GBP';
    if (text.contains('¥')) return 'JPY';
    if (text.contains('₹')) return 'INR';
    if (text.contains('C$') || text.contains('CAD')) return 'CAD';
    if (text.contains('A$') || text.contains('AUD')) return 'AUD';
    
    // Check for currency codes
    final currencyCodes = ['USD', 'EUR', 'GBP', 'JPY', 'CAD', 'AUD', 'CHF', 'CNY', 'INR'];
    for (final code in currencyCodes) {
      if (RegExp(r'\b$code\b').hasMatch(text.toUpperCase())) {
        return code;
      }
    }
    
    return 'USD'; // Default
  }

  Map<String, dynamic> _extractMerchant(List<String> lines) {
    if (lines.isEmpty) return {'name': null, 'confidence': 0.0};
    
    // Look for "welcome to" pattern
    for (final line in lines.take(5)) {
      final welcomeMatch = RegExp(r'(?:welcome to|thank you for visiting|at)\s+([A-Z][A-Za-z\s&\.]+)', caseSensitive: false).firstMatch(line);
      if (welcomeMatch != null) {
        return {'name': welcomeMatch.group(1)?.trim(), 'confidence': 0.9};
      }
    }
    
    // Take the first non-empty line that looks like a business name
    for (final line in lines.take(7)) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      
      // Skip lines that look like addresses, dates, or numbers
      if (trimmed.length < 2) continue;
      if (RegExp(r'^\d+').hasMatch(trimmed)) continue; // Starts with number
      if (RegExp(r'^\d{1,2}[\/\-]\d{1,2}[\/\-]\d{2,4}').hasMatch(trimmed)) continue; // Date
      if (RegExp(r'^[\d\.\$,]+$').hasMatch(trimmed)) continue; // Just numbers
      if (trimmed.contains('@') || trimmed.contains('www.')) continue; // Email or website
      
      // Clean up common suffixes
      String cleaned = trimmed.replaceAll(RegExp(r'\s+(?:INC|LLC|LTD|CO|CORP)\.?$'), '');
      cleaned = cleaned.replaceAll(RegExp(r'^#+\s*'), ''); // Remove leading #
      
      if (cleaned.length >= 2 && cleaned.length <= 50) {
        return {'name': cleaned, 'confidence': 0.7};
      }
    }
    
    // Fallback: use the longest text line from top portion
    final topLines = lines.take(10).where((l) => l.trim().length > 3).toList();
    if (topLines.isNotEmpty) {
      final longest = topLines.reduce((a, b) => a.length > b.length ? a : b);
      return {'name': longest.trim(), 'confidence': 0.4};
    }
    
    return {'name': null, 'confidence': 0.0};
  }

  Map<String, dynamic> _extractDate(List<String> lines) {
    // Common date formats
    final datePatterns = [
      RegExp(r'(\d{1,2}[\/\-]\d{1,2}[\/\-]\d{2,4})'), // MM/DD/YYYY or DD-MM-YYYY
      RegExp(r'(\d{4}[\/\-]\d{1,2}[\/\-]\d{1,2})'), // YYYY-MM-DD
      RegExp(r'(\w+\s+\d{1,2},?\s+\d{4})'), // Month DD, YYYY
      RegExp(r'(\d{1,2}\s+\w+\s+\d{4})'), // DD Month YYYY
      RegExp(r'(\d{2}\.\d{2}\.\d{4})'), // DD.MM.YYYY (European)
    ];
    
    for (final line in lines) {
      for (final pattern in datePatterns) {
        final match = pattern.firstMatch(line);
        if (match != null) {
          final dateStr = match.group(1)!;
          final parsedDate = _parseDate(dateStr);
          if (parsedDate != null) {
            // Verify it's a reasonable date (not too old, not in future)
            final now = DateTime.now();
            final fiveYearsAgo = DateTime(now.year - 5);
            if (parsedDate.isAfter(fiveYearsAgo) && parsedDate.isBefore(now.add(const Duration(days: 1)))) {
              return {'date': parsedDate, 'confidence': 0.85};
            }
          }
        }
      }
    }
    
    // Fallback: use today's date with low confidence
    return {'date': DateTime.now(), 'confidence': 0.2};
  }

  DateTime? _parseDate(String dateStr) {
    try {
      // Try various formats
      final formats = [
        RegExp(r'^(\d{1,2})[\/\-](\d{1,2})[\/\-](\d{4})$'), // MM/DD/YYYY or DD/MM/YYYY
        RegExp(r'^(\d{4})[\/\-](\d{1,2})[\/\-](\d{1,2})$'), // YYYY-MM-DD
        RegExp(r'^(\d{2})\.(\d{2})\.(\d{4})$'), // DD.MM.YYYY
      ];
      
      // MM/DD/YYYY or DD/MM/YYYY
      var match = formats[0].firstMatch(dateStr);
      if (match != null) {
        int first = int.parse(match.group(1)!);
        int second = int.parse(match.group(2)!);
        int year = int.parse(match.group(3)!);
        
        // Heuristic: if first > 12, it's DD/MM format
        if (first > 12) {
          return DateTime(year, second, first);
        } else if (second > 12) {
          return DateTime(year, first, second);
        } else {
          // Assume MM/DD/YYYY (US format)
          return DateTime(year, first, second);
        }
      }
      
      // YYYY-MM-DD
      match = formats[1].firstMatch(dateStr);
      if (match != null) {
        return DateTime(
          int.parse(match.group(1)!),
          int.parse(match.group(2)!),
          int.parse(match.group(3)!),
        );
      }
      
      // DD.MM.YYYY
      match = formats[2].firstMatch(dateStr);
      if (match != null) {
        return DateTime(
          int.parse(match.group(3)!),
          int.parse(match.group(2)!),
          int.parse(match.group(1)!),
        );
      }
      
      // Try parsing month names
      final months = {
        'january': 1, 'february': 2, 'march': 3, 'april': 4, 'may': 5, 'june': 6,
        'july': 7, 'august': 8, 'september': 9, 'october': 10, 'november': 11, 'december': 12,
        'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'jun': 6, 'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
      };
      
      final monthMatch = RegExp(r'(\w+)\s+(\d{1,2}),?\s+(\d{4})', caseSensitive: false).firstMatch(dateStr);
      if (monthMatch != null) {
        final monthName = monthMatch.group(1)!.toLowerCase();
        final day = int.parse(monthMatch.group(2)!);
        final year = int.parse(monthMatch.group(3)!);
        if (months.containsKey(monthName)) {
          return DateTime(year, months[monthName]!, day);
        }
      }
    } catch (e) {
      return null;
    }
    
    return null;
  }

  Map<String, dynamic> _extractFinancialData(List<String> lines, String? currency) {
    final items = <ParsedItem>[];
    double? subtotal;
    double? tax;
    double? total;
    double totalConfidence = 0.5;
    double itemsConfidence = 0.5;
    
    // Patterns for amounts
    final amountPattern = r'[\$€£¥]?\s*(\d{1,3}(?:[,\.\s]\d{3})*(?:[\.:]\d{2})?)';
    final currencySymbol = currency == 'USD' ? r'\$' : currency ?? r'\$';
    
    // Keywords for totals
    final totalKeywords = ['total', 'amount due', 'balance due', 'grand total', 'amount', 'balance', 'payment due'];
    final subtotalKeywords = ['subtotal', 'sub total', 'subtotal before tax', 'net'];
    final taxKeywords = ['tax', 'vat', 'gst', 'hst', 'pst', 'sales tax', 'service charge'];
    
    String? foundTotalLine;
    double? maxTotalAmount;
    
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].toLowerCase();
      final originalLine = lines[i];
      
      // Look for total
      for (final keyword in totalKeywords) {
        if (line.contains(keyword)) {
          final amountMatch = RegExp(amountPattern).firstMatch(originalLine);
          if (amountMatch != null) {
            final amountStr = amountMatch.group(1)!.replaceAll(RegExp(r'[,\s]'), '');
            final amount = double.tryParse(amountStr);
            if (amount != null && amount > 0) {
              // Usually the last/bottom-most total is the grand total
              if (maxTotalAmount == null || amount > maxTotalAmount) {
                total = amount;
                maxTotalAmount = amount;
                foundTotalLine = originalLine;
                totalConfidence = 0.9;
              }
            }
          }
        }
      }
      
      // Look for subtotal
      for (final keyword in subtotalKeywords) {
        if (line.contains(keyword)) {
          final amountMatch = RegExp(amountPattern).firstMatch(originalLine);
          if (amountMatch != null) {
            final amountStr = amountMatch.group(1)!.replaceAll(RegExp(r'[,\s]'), '');
            subtotal = double.tryParse(amountStr);
          }
        }
      }
      
      // Look for tax
      for (final keyword in taxKeywords) {
        if (line.contains(keyword)) {
          final amountMatch = RegExp(amountPattern).firstMatch(originalLine);
          if (amountMatch != null) {
            final amountStr = amountMatch.group(1)!.replaceAll(RegExp(r'[,\s]'), '');
            tax = double.tryParse(amountStr);
          }
          // Also look for tax percentage
          final percentMatch = RegExp(r'(\d{1,2}(?:\.\d+)?)\s*%').firstMatch(originalLine);
          if (percentMatch != null && tax == null) {
            // Tax rate found but not amount
          }
        }
      }
    }
    
    // If no explicit total found, look for the largest amount at the bottom
    if (total == null) {
      final bottomLines = lines.skip(math.max(0, lines.length - 10)).toList();
      double? largestAmount;
      
      for (final line in bottomLines) {
        // Match currency followed by amount
        final amountMatches = RegExp(r'$currencySymbol?\s*(\d{1,3}(?:[,\.\s]\d{3})*(?:[\.:]\d{2})?)').allMatches(line);
        for (final match in amountMatches) {
          final amountStr = match.group(1)!.replaceAll(RegExp(r'[,\s]'), '');
          final amount = double.tryParse(amountStr);
          if (amount != null && amount > 0) {
            if (largestAmount == null || amount > largestAmount) {
              largestAmount = amount;
            }
          }
        }
      }
      
      if (largestAmount != null) {
        total = largestAmount;
        totalConfidence = 0.6;
      }
    }
    
    // Extract line items (patterns like "Item Name ....... $XX.XX" or tabular)
    itemsConfidence = _extractLineItems(lines, items, currency);
    
    // Validate consistency: items sum should be close to subtotal
    if (items.isNotEmpty && subtotal != null) {
      final itemsSum = items.fold<double>(0.0, (sum, item) => sum + (item.price * (item.quantity ?? 1)));
      final difference = (itemsSum - subtotal).abs();
      if (difference > 1.0) {
        // Significant difference, lower confidence
        itemsConfidence *= 0.7;
      }
    }
    
    // Auto-calculate subtotal if we have total and tax
    if (subtotal == null && total != null && tax != null) {
      subtotal = total - tax;
    }
    
    // Auto-calculate tax if we have total and subtotal
    if (tax == null && total != null && subtotal != null) {
      tax = total - subtotal;
    }
    
    return {
      'items': items,
      'subtotal': subtotal,
      'tax': tax,
      'total': total,
      'totalConfidence': totalConfidence,
      'itemsConfidence': itemsConfidence,
    };
  }

  double _extractLineItems(List<String> lines, List<ParsedItem> items, String? currency) {
    double confidence = 0.5;
    int itemsFound = 0;
    
    final currencySymbol = currency == 'USD' ? r'\$' : currency ?? r'\$';
    // Pattern for item lines: text followed by price
    final itemPattern = RegExp(r'^([A-Za-z][A-Za-z0-9\s\.\-\&\'\"]{2,30})\s*[\.\s]*$currencySymbol?\s*(\d{1,3}(?:[,\.\s]\d{3})*(?:[\.:]\d{2})?)\s*$');
    
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      
      // Skip header/footer lines
      if (trimmed.length < 5) continue;
      if (RegExp(r'(^(?:welcome|thank|visit|phone|email|www\.|http|#|\*\*\*)|(?:tax|total|subtotal|balance|change|cash|card|visa|master|american))', caseSensitive: false).hasMatch(trimmed)) {
        continue;
      }
      
      final match = itemPattern.firstMatch(trimmed);
      if (match != null) {
        final name = match.group(1)!.trim();
        final priceStr = match.group(2)!.replaceAll(RegExp(r'[,\s]'), '');
        final price = double.tryParse(priceStr);
        
        if (name.isNotEmpty && price != null && price > 0 && price < 10000) {
          items.add(ParsedItem(
            name: name,
            price: price,
            quantity: 1,
          ));
          itemsFound++;
        }
      }
    }
    
    // Alternative: look for tabular patterns (quantity x description @ price)
    final qtyPattern = RegExp(r'(\d+)\s*[xX×]\s*(.+?)\s+(?:@?\s*)[$€£¥]?\s*(\d{1,3}(?:[,\.\s]\d{3})*(?:[\.:]\d{2})?)');
    
    for (final line in lines) {
      final match = qtyPattern.firstMatch(line);
      if (match != null) {
        final qty = int.tryParse(match.group(1)!);
        final name = match.group(2)!.trim();
        final priceStr = match.group(3)!.replaceAll(RegExp(r'[,\s]'), '');
        final price = double.tryParse(priceStr);
        
        if (qty != null && name.isNotEmpty && price != null && price > 0) {
          // Check if we already have this item
          final existingIndex = items.indexWhere((item) => item.name.toLowerCase() == name.toLowerCase());
          if (existingIndex >= 0) {
            // Update quantity
            final existing = items[existingIndex];
            items[existingIndex] = existing.copyWith(
              quantity: (existing.quantity ?? 1) + qty,
            );
          } else {
            items.add(ParsedItem(
              name: name,
              price: price,
              quantity: qty,
            ));
            itemsFound++;
          }
        }
      }
    }
    
    if (itemsFound > 0) {
      confidence = math.min(0.9, 0.5 + (itemsFound * 0.05));
    }
    
    return confidence;
  }

  Map<String, dynamic> _extractPaymentMethod(List<String> lines) {
    final paymentMethods = {
      'visa': 'Visa',
      'mastercard': 'MasterCard',
      'master': 'MasterCard',
      'amex': 'American Express',
      'american express': 'American Express',
      'discover': 'Discover',
      'credit card': 'Credit Card',
      'debit card': 'Debit Card',
      'cash': 'Cash',
      'apple pay': 'Apple Pay',
      'google pay': 'Google Pay',
      'paypal': 'PayPal',
      'chip': 'Chip Card',
      'contactless': 'Contactless',
      'nfc': 'Contactless',
    };
    
    for (final line in lines) {
      final lowerLine = line.toLowerCase();
      for (final key in paymentMethods.keys) {
        if (lowerLine.contains(key)) {
          return {'method': paymentMethods[key], 'confidence': 0.8};
        }
      }
    }
    
    return {'method': null, 'confidence': 0.0};
  }

  int _calculateOverallConfidence(Map<String, double> fieldConfidence) {
    if (fieldConfidence.isEmpty) return 0;
    
    final weights = {
      'merchant': 0.2,
      'date': 0.15,
      'total': 0.35,
      'items': 0.2,
      'payment': 0.1,
    };
    
    double weightedSum = 0.0;
    double totalWeight = 0.0;
    
    for (final entry in fieldConfidence.entries) {
      final weight = weights[entry.key] ?? 0.1;
      weightedSum += entry.value * weight;
      totalWeight += weight;
    }
    
    if (totalWeight == 0) return 50;
    
    return (weightedSum / totalWeight * 100).round();
  }

  void dispose() {
    _textRecognizer.close();
  }
}

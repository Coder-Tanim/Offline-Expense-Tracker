import 'package:freezed_annotation/freezed_annotation.dart';

part 'receipt.freezed.dart';
part 'receipt.g.dart';

@freezed
class Receipt with _$Receipt {
  const factory Receipt({
    required String id, // UUID v4
    required String merchantName,
    required DateTime date,
    required List<ReceiptItem> items,
    required double subtotal,
    required double tax,
    required double total,
    String? paymentMethod,
    String? category, // auto-categorized
    required DateTime scannedAt,
    String? imagePath, // local file path
    required int confidenceScore, // OCR confidence 0-100
    String? rawText, // backup of raw OCR text
    String? currency, // detected currency symbol/code
    String? notes,
  }) = _Receipt;

  factory Receipt.fromJson(Map<String, dynamic> json) => _$ReceiptFromJson(json);
}

@freezed
class ReceiptItem with _$ReceiptItem {
  const factory ReceiptItem({
    required String name,
    required double price,
    int? quantity,
    String? category,
    String? notes,
  }) = _ReceiptItem;

  factory ReceiptItem.fromJson(Map<String, dynamic> json) =>
      _$ReceiptItemFromJson(json);
}

/// Represents the result of OCR processing before creating a receipt
@freezed
class OcrResult with _$OcrResult {
  const factory OcrResult({
    required String rawText,
    required List<TextBlock> textBlocks,
    required DateTime processedAt,
    String? errorMessage,
  }) = _OcrResult;
}

@freezed
class TextBlock with _$TextBlock {
  const factory TextBlock({
    required String text,
    required List<TextLine> lines,
    required Rect boundingBox,
    double? confidence,
  }) = _TextBlock;
}

@freezed
class TextLine with _$TextLine {
  const factory TextLine({
    required String text,
    required List<TextElement> elements,
    required Rect boundingBox,
    double? confidence,
  }) = _TextLine;
}

@freezed
class TextElement with _$TextElement {
  const factory TextElement({
    required String text,
    required Rect boundingBox,
    double? confidence,
  }) = _TextElement;
}

/// Parsed receipt data extracted from OCR text
@freezed
class ParsedReceiptData with _$ParsedReceiptData {
  const factory ParsedReceiptData({
    String? merchantName,
    DateTime? date,
    required List<ParsedItem> items,
    double? subtotal,
    double? tax,
    double? total,
    String? paymentMethod,
    String? currency,
    required int confidenceScore,
    Map<String, double>? fieldConfidence, // confidence per field
  }) = _ParsedReceiptData;
}

@freezed
class ParsedItem with _$ParsedItem {
  const factory ParsedItem({
    required String name,
    required double price,
    int? quantity,
    String? category,
  }) = _ParsedItem;
}

/// Duplicate detection result
@freezed
class DuplicateCheckResult with _$DuplicateCheckResult {
  const factory DuplicateCheckResult({
    required bool isDuplicate,
    required DuplicateProbability probability,
    String? matchingReceiptId,
    required List<String> matchReasons,
  }) = _DuplicateCheckResult;
}

enum DuplicateProbability { high, medium, low }

/// Category model for expense categorization
@freezed
class Category with _$Category {
  const factory Category({
    required String id,
    required String name,
    required String colorHex,
    required String iconName,
    required List<String> keywords,
    bool isDefault,
  }) = _Category;

  factory Category.fromJson(Map<String, dynamic> json) =>
      _$CategoryFromJson(json);
}

/// Merchant to category mapping for learning user preferences
@freezed
class MerchantCategoryMapping with _$MerchantCategoryMapping {
  const factory MerchantCategoryMapping({
    required String id,
    required String merchantName,
    required String categoryId,
    required DateTime createdAt,
    int usageCount,
  }) = _MerchantCategoryMapping;
}

/// Duplicate flag stored in database
@freezed
class DuplicateFlag with _$DuplicateFlag {
  const factory DuplicateFlag({
    required String id,
    required String receiptId,
    required String suspectedDuplicateId,
    required DuplicateProbability probability,
    required DateTime flaggedAt,
  }) = _DuplicateFlag;
}

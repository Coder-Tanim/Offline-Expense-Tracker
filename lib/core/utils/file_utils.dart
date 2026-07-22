import 'dart:io';
import 'package:path_provider/path_provider.dart';

/// Utility class for file operations
class FileUtils {
  /// Get the receipts directory path
  static Future<String> getReceiptsDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final receiptsDir = Directory('${appDir.path}/receipts');
    
    if (!await receiptsDir.exists()) {
      await receiptsDir.create(recursive: true);
    }
    
    return receiptsDir.path;
  }

  /// Save image to receipts directory
  static Future<String> saveReceiptImage(File imageFile, {String? customName}) async {
    final receiptsDir = await getReceiptsDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final fileName = customName ?? 'receipt_$timestamp.jpg';
    final savedPath = '$receiptsDir/$fileName';
    
    final savedImage = await imageFile.copy(savedPath);
    return savedImage.path;
  }

  /// Delete receipt image
  static Future<void> deleteReceiptImage(String imagePath) async {
    final file = File(imagePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Get file size in bytes
  static Future<int> getFileSize(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      return await file.length();
    }
    return 0;
  }

  /// Format file size for display
  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Check if file exists
  static Future<bool> fileExists(String filePath) async {
    return File(filePath).exists();
  }

  /// Compress image (placeholder - would use image package in production)
  static Future<File> compressImage(File imageFile, {int quality = 80}) async {
    // In production, use the image package:
    // final image.Image original = decodeImage(await imageFile.readAsBytes());
    // final compressed = encodeJpg(original, quality: quality);
    // return File(imageFile.path)..writeAsBytesSync(compressed);
    
    // For now, return original
    return imageFile;
  }

  /// Get database backup path
  static Future<String> getBackupDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final backupDir = Directory('${appDir.path}/backups');
    
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    
    return backupDir.path;
  }
}

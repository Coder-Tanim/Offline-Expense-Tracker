import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/camera/presentation/camera_screen.dart';
import '../features/receipts/presentation/home_screen.dart';
import '../features/receipts/presentation/receipt_detail_screen.dart';
import '../features/receipts/presentation/history_screen.dart';
import '../features/ocr/presentation/ocr_review_screen.dart';
import '../features/export/presentation/export_screen.dart';
import '../features/categories/presentation/categories_screen.dart';

/// GoRouter configuration for the app
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/home',
    routes: [
      // Home/Dashboard
      GoRoute(
        path: '/home',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
      
      // Camera Capture
      GoRoute(
        path: '/camera',
        name: 'camera',
        builder: (context, state) => const CameraScreen(),
      ),
      
      // Receipt Detail
      GoRoute(
        path: '/receipt/:id',
        name: 'receiptDetail',
        builder: (context, state) {
          final receiptId = state.pathParameters['id']!;
          return ReceiptDetailScreen(receiptId: receiptId);
        },
      ),
      
      // OCR Review (after scanning)
      GoRoute(
        path: '/ocr-review',
        name: 'ocrReview',
        builder: (context, state) {
          final imagePath = state.uri.queryParameters['imagePath'];
          final rawText = state.uri.queryParameters['rawText'];
          return OcrReviewScreen(
            imagePath: imagePath,
            rawText: rawText,
          );
        },
      ),
      
      // History (all receipts)
      GoRoute(
        path: '/history',
        name: 'history',
        builder: (context, state) => const HistoryScreen(),
      ),
      
      // Export
      GoRoute(
        path: '/export',
        name: 'export',
        builder: (context, state) => const ExportScreen(),
      ),
      
      // Categories Management
      GoRoute(
        path: '/categories',
        name: 'categories',
        builder: (context, state) => const CategoriesScreen(),
      ),
    ],
    errorBuilder: (context, state) => const HomeScreen(),
  );
});

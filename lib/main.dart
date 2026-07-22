import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize database before running app
  // await DatabaseHelper.instance.initDatabase();
  
  runApp(
    const ProviderScope(
      child: ReceiptLensApp(),
    ),
  );
}

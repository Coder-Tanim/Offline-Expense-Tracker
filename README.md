# Receipt Lens - Offline Expense Tracker

A complete Flutter application that scans receipts using on-device OCR, extracts structured data (items, prices, tax, merchant), categorizes expenses, detects duplicates, and exports reports — all working **100% offline** for privacy.

## Features

### 🔒 Privacy-First & Offline
- **No internet required** - All processing happens on your device
- **No cloud storage** - Data stored locally in SQLite database
- **On-device OCR** - Google ML Kit Text Recognition (bundled models)
- **No analytics SDKs** - Your spending data stays private

### 📷 Camera & Receipt Capture
- Full-screen camera with alignment guides
- Auto-focus and exposure lock
- Flash toggle (on/off/auto)
- Gallery fallback for existing photos
- Image preprocessing and auto-crop support

### 🤖 On-Device OCR
- Google ML Kit integration
- Robust receipt parser with regex + heuristics
- Extracts: Merchant, Date, Items, Subtotal, Tax, Total, Payment Method
- Currency detection (USD, EUR, GBP, JPY, etc.)
- Confidence scoring (0-100%) per field
- Manual correction UI after scanning

### 📊 Expense Dashboard
- Monthly spending summary with trend indicators
- Category breakdown pie chart
- Recent receipts list with swipe actions
- Spending trend line charts (6 months)
- Full-text search across merchants and items

### 🏷️ Auto-Categorization
- 9 default categories with keyword matching
- Learns from user overrides
- Category colors and icons
- Custom category support

### 🔍 Duplicate Detection
- Compares against last 30 days of receipts
- Three probability levels: High, Medium, Low
- Side-by-side comparison before saving
- Levenshtein distance for fuzzy merchant matching

### 📤 Export & Reports
- CSV export for spreadsheets
- PDF formatted reports
- JSON full data backup
- Date range filtering
- Tax report mode

## Project Structure

```
lib/
├── main.dart                 # App entry point
├── app.dart                  # Root widget with providers
├── router.dart               # GoRouter configuration
├── core/
│   ├── constants/
│   │   ├── app_colors.dart   # Theme colors
│   │   └── app_strings.dart  # Localized strings
│   ├── theme/
│   │   └── app_theme.dart    # Material theme config
│   └── widgets/              # Reusable widgets
├── data/
│   ├── models/
│   │   └── receipt.dart      # Freezed data models
│   ├── repositories/
│   │   └── receipt_repository.dart
│   └── local/
│       └── database.dart     # SQLite via sqflite
└── features/
    ├── camera/
    │   └── presentation/
    │       └── camera_screen.dart
    ├── ocr/
    │   ├── services/
    │   │   └── ocr_service.dart
    │   └── presentation/
    │       └── ocr_review_screen.dart
    ├── receipts/
    │   └── presentation/
    │       ├── home_screen.dart
    │       ├── history_screen.dart
    │       └── receipt_detail_screen.dart
    ├── categories/
    │   ├── categorization_service.dart
    │   └── presentation/
    │       └── categories_screen.dart
    ├── duplicates/
    │   └── duplicate_detection_service.dart
    └── export/
        └── presentation/
            └── export_screen.dart
```

## Dependencies

### Core
- `flutter_riverpod` - State management
- `go_router` - Navigation
- `freezed_annotation` - Immutable models
- `sqflite` - Local database
- `path_provider` - File paths

### Camera & OCR
- `camera` - Camera access
- `image_picker` - Gallery selection
- `google_mlkit_text_recognition` - On-device OCR

### UI & Charts
- `fl_chart` - Pie and line charts
- `phosphor_flutter` - Icons
- `shimmer` - Loading effects
- `flutter_slidable` - Swipe actions

### Export
- `pdf` - PDF generation
- `csv` - CSV export
- `share_plus` - Sharing files

## Getting Started

### Prerequisites
- Flutter 3.x (stable channel)
- Dart 3.x
- iOS 12+ or Android API 21+

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd receipt_lens

# Install dependencies
flutter pub get

# Generate code (for freezed/json_serializable)
flutter pub run build_runner build --delete-conflicting-outputs

# Run the app
flutter run
```

### Building APK for Android

For detailed build instructions, see [BUILD_APK.md](BUILD_APK.md).

Quick build commands:
```bash
# Build debug APK
flutter build apk --debug

# Build release APK (split per ABI for smaller files)
flutter build apk --release --split-per-abi

# Build universal release APK (single file)
flutter build apk --release
```

Generated APKs will be in `build/app/outputs/flutter-apk/`:
- `app-release.apk` - Universal APK (works on all devices)
- `app-arm64-v8a-release.apk` - Modern 64-bit ARM devices
- `app-armeabi-v7a-release.apk` - Older 32-bit ARM devices
- `app-x86_64-release.apk` - Emulators and some tablets

### Platform Setup

#### iOS
Add to `ios/Runner/Info.plist`:
```xml
<key>NSCameraUsageDescription</key>
<string>We need camera access to scan receipts</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>We need photo library access to pick receipt images</string>
```

#### Android
Add to `android/app/src/main/AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE"/>
```

## Testing

```bash
# Run unit tests
flutter test

# Run with coverage
flutter test --coverage
```

## Architecture Decisions

### Why Riverpod?
- Compile-time safety
- Better testing support
- No BuildContext required
- Automatic disposal

### Why SQLite?
- Mature and reliable
- Full-text search support
- Complex queries for analytics
- Easy backup/restore

### Why On-Device ML Kit?
- Works offline
- No API costs
- Privacy-preserving
- Fast processing

## Roadmap

- [ ] Biometric authentication
- [ ] Multi-currency conversion
- [ ] Budget tracking
- [ ] Recurring expense detection
- [ ] Receipt image compression optimization
- [ ] Dark mode improvements
- [ ] Widget for home screen
- [ ] Apple Watch / Wear OS companion

## License

MIT License - See LICENSE file for details

## Contributing

Contributions are welcome! Please read our contributing guidelines before submitting PRs.

---

Built with ❤️ for privacy-conscious expense tracking

# 📱 Build Receipt Lens APK

## Quick Start

Since Flutter is not installed in this environment, follow these steps on your local machine:

### Option 1: Run the Build Script (Recommended)

```bash
# Make sure Flutter is installed and in PATH
./build_apk.sh
```

### Option 2: Manual Build Commands

```bash
# 1. Clean previous builds
flutter clean

# 2. Get dependencies
flutter pub get

# 3. Run code generation
dart run build_runner build --delete-conflicting-outputs

# 4. Build release APK (split per ABI for smaller files)
flutter build apk --release --split-per-abi

# 5. Or build universal APK (single file, larger size)
flutter build apk --release
```

## Output Locations

After successful build, APKs will be located at:

- **Universal APK**: `build/app/outputs/flutter-apk/app-release.apk`
- **ARM64** (most modern Android): `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`
- **ARMv7** (older devices): `build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk`
- **x86_64** (emulators): `build/app/outputs/flutter-apk/app-x86_64-release.apk`

## Installation

### Via ADB (USB Debugging)
```bash
adb install build/app/outputs/flutter-apk/app-release.apk
```

### Direct Transfer
1. Copy the APK file to your Android device
2. Open the file manager on your device
3. Tap the APK file to install
4. Grant "Install from Unknown Sources" permission if prompted

## Prerequisites

Ensure you have:

- ✅ **Flutter SDK** (3.x stable channel)
- ✅ **Dart SDK** (3.x)
- ✅ **Android Studio** or **Android SDK** with command-line tools
- ✅ **Java Development Kit** (JDK 11 or higher)
- ✅ **Android SDK Platform** (API 21 or higher)
- ✅ **Android SDK Build-Tools**

### Verify Installation

```bash
flutter doctor -v
```

All checks should pass before building.

## Troubleshooting

### Issue: "Flutter not found"
**Solution**: Add Flutter to your PATH
```bash
export PATH="$PATH:/path/to/flutter/bin"
```

### Issue: "License not accepted"
**Solution**: Accept Android licenses
```bash
flutter doctor --android-licenses
```

### Issue: "Build failed with error"
**Solution**: Clean and rebuild
```bash
flutter clean
flutter pub get
flutter build apk --release
```

### Issue: "Missing keystore for signing"
**Note**: Debug builds are automatically signed. For release builds, you may want to create a keystore:

```bash
keytool -genkey -v -keystore ~/receipt-lens-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias receipt-lens
```

Then configure `android/app/build.gradle` with signing configs.

## File Sizes (Approximate)

- Universal APK: ~50-70 MB
- Split APKs: ~15-25 MB each

## Next Steps

After installing the APK:

1. Launch the app on your device
2. Grant camera permissions when prompted
3. Start scanning receipts!
4. All data stays on your device (100% offline)

---

**Note**: The first launch may take longer as ML Kit downloads on-device models. Subsequent launches will be faster.

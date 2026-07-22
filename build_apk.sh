#!/bin/bash
# Build Script for Receipt Lens APK
# Run this script on your local machine with Flutter installed

set -e

echo "🚀 Starting Receipt Lens APK Build Process..."

# Check if Flutter is installed
if ! command -v flutter &> /dev/null; then
    echo "❌ Flutter is not installed or not in PATH"
    echo "Please install Flutter from https://docs.flutter.dev/get-started/install"
    exit 1
fi

echo "✅ Flutter found: $(flutter --version | head -n 1)"

# Clean previous builds
echo "🧹 Cleaning previous builds..."
flutter clean

# Get dependencies
echo "📦 Getting dependencies..."
flutter pub get

# Run code generation (build_runner)
echo "⚙️ Running code generation..."
dart run build_runner build --delete-conflicting-outputs

# Analyze code
echo "🔍 Analyzing code..."
flutter analyze || echo "⚠️ Analysis completed with warnings (continuing...)"

# Create release build directory
mkdir -p build/release

# Build APK (Release mode)
echo "🏗️ Building Release APK..."
flutter build apk --release --split-per-abi

# Also build universal APK (single file for all architectures)
echo "🏗️ Building Universal APK..."
flutter build apk --release

# Display build results
echo ""
echo "✅ Build Complete!"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📱 Generated APK files:"
echo ""

if [ -f "build/app/outputs/flutter-apk/app-release.apk" ]; then
    UNIVERSAL_SIZE=$(du -h "build/app/outputs/flutter-apk/app-release.apk" | cut -f1)
    echo "   📦 Universal APK: build/app/outputs/flutter-apk/app-release.apk ($UNIVERSAL_SIZE)"
fi

if [ -f "build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk" ]; then
    ARMV7_SIZE=$(du -h "build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk" | cut -f1)
    echo "   📦 ARMv7 APK: build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk ($ARMV7_SIZE)"
fi

if [ -f "build/app/outputs/flutter-apk/app-arm64-v8a-release.apk" ]; then
    ARM64_SIZE=$(du -h "build/app/outputs/flutter-apk/app-arm64-v8a-release.apk" | cut -f1)
    echo "   📦 ARM64 APK: build/app/outputs/flutter-apk/app-arm64-v8a-release.apk ($ARM64_SIZE)"
fi

if [ -f "build/app/outputs/flutter-apk/app-x86_64-release.apk" ]; then
    X86_SIZE=$(du -h "build/app/outputs/flutter-apk/app-x86_64-release.apk" | cut -f1)
    echo "   📦 x86_64 APK: build/app/outputs/flutter-apk/app-x86_64-release.apk ($X86_SIZE)"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "💡 Installation Instructions:"
echo "   • Universal APK works on all devices (larger file size)"
echo "   • Split APKs are smaller but device-specific"
echo "   • Install via: adb install build/app/outputs/flutter-apk/app-release.apk"
echo "   • Or transfer APK to device and tap to install"
echo ""
echo "🎉 Receipt Lens is ready to use!"

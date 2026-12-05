#!/usr/bin/env bash
# Builds a runnable menu bar .app from the Swift package, ad-hoc signed so it
# runs locally without an Apple Developer account.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG="${CONFIG:-release}"
VERSION="${VERSION:-1.1.0}"
BUILD_NUMBER="${BUILD_NUMBER:-2}"
SWIFT_EXTRA_ARGS="${SWIFT_EXTRA_ARGS:-}"
# Set UNIVERSAL=1 to cross-build for Apple silicon and Intel in one bundle.
# Kept as a plain string because macOS ships Bash 3.2, where expanding an
# empty array under `set -u` raises "unbound variable".
ARCH_ARGS=""
if [[ "${UNIVERSAL:-0}" == "1" ]]; then
    ARCH_ARGS="--arch arm64 --arch x86_64"
fi
APP_NAME="NezhaCyberDevToolKit"
SWIFT_PRODUCT="NezhaCyberDevToolKit"
BUNDLE_ID="dev.nezha.cyber.devtoolkit"
APP="$ROOT/dist/${APP_NAME}.app"

if ! command -v swift >/dev/null 2>&1; then
    echo "swift not found. Install Xcode or the Command Line Tools." >&2
    exit 1
fi

echo "==> swift build -c $CONFIG"
swift build --package-path "$ROOT" -c "$CONFIG" $SWIFT_EXTRA_ARGS $ARCH_ARGS

BIN_DIR="$(swift build --package-path "$ROOT" -c "$CONFIG" $SWIFT_EXTRA_ARGS $ARCH_ARGS --show-bin-path)"
BIN="$BIN_DIR/$SWIFT_PRODUCT"
if [[ ! -x "$BIN" ]]; then
    echo "build product not found at $BIN" >&2
    exit 1
fi

echo "==> assemble $APP"
if [[ -d "$APP" ]]; then
    rm -r "$APP"
fi
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
install -m 755 "$BIN" "$APP/Contents/MacOS/$APP_NAME"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
if [[ -f "$ROOT/Resources/AppIcon.icns" ]]; then
    cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
fi

PLIST="$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleExecutable $APP_NAME" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleName $APP_NAME" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $BUNDLE_ID" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NUMBER" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :LSMinimumSystemVersion 13.0" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleIconFile AppIcon" "$PLIST"

echo "==> ad-hoc codesign"
codesign --force --sign - \
    --entitlements "$ROOT/Resources/NezhaCyberDevToolKit.entitlements" \
    "$APP"

echo
echo "Built: $APP"
echo "Run:   open \"$APP\""

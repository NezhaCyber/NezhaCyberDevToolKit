#!/usr/bin/env bash
# Regenerates the raster brand assets and the application icon from the SVG
# masters in docs/assets/brand.
#
# Requirements: rsvg-convert (brew install librsvg) and the macOS iconutil
# command. The generated files are committed, so contributors only need this
# script when the artwork changes.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BRAND="$ROOT/docs/assets/brand"
ICONSET="$ROOT/.build/AppIcon.iconset"
ICNS="$ROOT/Resources/AppIcon.icns"

if ! command -v rsvg-convert >/dev/null 2>&1; then
    echo "rsvg-convert not found. Install it with: brew install librsvg" >&2
    exit 1
fi

mkdir -p "$BRAND" "$ROOT/Resources"

render() {
    local source="$1" width="$2" output="$3"
    rsvg-convert -w "$width" -h "$width" "$source" -o "$output"
}

echo "==> app icon PNG exports"
for size in 16 32 64 128 256 512 1024; do
    render "$BRAND/app-icon.svg" "$size" "$BRAND/app-icon-$size.png"
done

echo "==> mark and wordmark exports"
rsvg-convert -w 512 -h 512 "$BRAND/mark.svg" -o "$BRAND/mark.png"
rsvg-convert -w 1240 "$BRAND/wordmark-light.svg" -o "$BRAND/wordmark-light.png"
rsvg-convert -w 1240 "$BRAND/wordmark-dark.svg" -o "$BRAND/wordmark-dark.png"
rsvg-convert -w 1280 -h 640 "$BRAND/social-preview.svg" -o "$BRAND/social-preview.png"
rsvg-convert -w 660 -h 420 "$BRAND/dmg-background.svg" -o "$BRAND/dmg-background.png"

echo "==> favicon"
rsvg-convert -w 64 -h 64 "$BRAND/mark.svg" -o "$ROOT/docs/favicon.png"

echo "==> AppIcon.icns"
rm -rf "$ICONSET"
mkdir -p "$ICONSET"
render "$BRAND/app-icon.svg" 16   "$ICONSET/icon_16x16.png"
render "$BRAND/app-icon.svg" 32   "$ICONSET/icon_16x16@2x.png"
render "$BRAND/app-icon.svg" 32   "$ICONSET/icon_32x32.png"
render "$BRAND/app-icon.svg" 64   "$ICONSET/icon_32x32@2x.png"
render "$BRAND/app-icon.svg" 128  "$ICONSET/icon_128x128.png"
render "$BRAND/app-icon.svg" 256  "$ICONSET/icon_128x128@2x.png"
render "$BRAND/app-icon.svg" 256  "$ICONSET/icon_256x256.png"
render "$BRAND/app-icon.svg" 512  "$ICONSET/icon_256x256@2x.png"
render "$BRAND/app-icon.svg" 512  "$ICONSET/icon_512x512.png"
render "$BRAND/app-icon.svg" 1024 "$ICONSET/icon_512x512@2x.png"
iconutil --convert icns "$ICONSET" --output "$ICNS"

echo
echo "Wrote $ICNS"
echo "Wrote PNG exports under $BRAND"

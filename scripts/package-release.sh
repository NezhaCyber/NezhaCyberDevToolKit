#!/usr/bin/env bash
# Builds a local, distributable release without an Apple Developer account:
#   dist/release/NezhaCyberDevToolKit-<version>.dmg   drag-to-Applications
#   dist/release/NezhaCyberDevToolKit-<version>.pkg   installer to /Applications
#   dist/release/SHA256SUMS.txt
#   dist/release/INSTALL.md
#
# The app is ad hoc signed by scripts/build-app.sh. The DMG and PKG are not
# Developer ID signed or notarised, so macOS will ask the user to confirm the
# first launch (or the user can remove the quarantine attribute).
#
# Usage:
#   ./scripts/package-release.sh [--skip-build]
#
# Environment:
#   VERSION       default 1.1.0
#   BUILD_NUMBER  default 2
#   OUT_DIR       default dist/release
#   UNIVERSAL     default 1 for release artifacts

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="${VERSION:-1.1.0}"
BUILD_NUMBER="${BUILD_NUMBER:-2}"
APP_NAME="NezhaCyberDevToolKit"
BUNDLE_ID="dev.nezha.cyber.devtoolkit"
OUT_DIR="${OUT_DIR:-$ROOT/dist/release}"
APP="$ROOT/dist/$APP_NAME.app"
STAGE="$ROOT/dist/.release-stage"
DMG="$OUT_DIR/$APP_NAME-$VERSION.dmg"
PKG="$OUT_DIR/$APP_NAME-$VERSION.pkg"
BACKGROUND="$ROOT/docs/assets/brand/dmg-background.png"
VOLUME_NAME="$APP_NAME $VERSION"
SKIP_BUILD=0

if [[ "${1:-}" == "--skip-build" ]]; then
    SKIP_BUILD=1
fi

mkdir -p "$OUT_DIR"

if [[ "$SKIP_BUILD" -eq 0 ]]; then
    VERSION="$VERSION" BUILD_NUMBER="$BUILD_NUMBER" UNIVERSAL="${UNIVERSAL:-1}" \
        "$ROOT/scripts/build-app.sh"
fi

if [[ ! -d "$APP" ]]; then
    echo "Missing $APP. Run scripts/build-app.sh first." >&2
    exit 1
fi

clean_dir() {
    local dir="$1"
    if [[ -d "$dir" ]]; then
        rm -r "$dir"
    fi
    mkdir -p "$dir"
}

# --- DMG ---------------------------------------------------------------

echo "==> staging DMG"
clean_dir "$STAGE/dmg"
ditto "$APP" "$STAGE/dmg/$APP_NAME.app"

if [[ -f "$DMG" ]]; then
    rm -f "$DMG"
fi

if command -v create-dmg >/dev/null 2>&1; then
    echo "==> create-dmg"
    if ! create-dmg \
        --volname "$VOLUME_NAME" \
        --volicon "$ROOT/Resources/AppIcon.icns" \
        --background "$BACKGROUND" \
        --window-pos 200 120 \
        --window-size 660 420 \
        --text-size 13 \
        --icon-size 128 \
        --icon "$APP_NAME.app" 165 205 \
        --hide-extension "$APP_NAME.app" \
        --app-drop-link 495 205 \
        --no-internet-enable \
        --filesystem HFS+ \
        --format UDZO \
        "$DMG" "$STAGE/dmg" >/dev/null; then
        echo "create-dmg failed; falling back to a plain DMG" >&2
        rm -f "$DMG"
    fi
fi

if [[ ! -f "$DMG" ]]; then
    echo "==> hdiutil fallback"
    if [[ -e "$STAGE/dmg/Applications" ]]; then
        rm "$STAGE/dmg/Applications"
    fi
    ln -s /Applications "$STAGE/dmg/Applications"
    hdiutil create \
        -volname "$VOLUME_NAME" \
        -srcfolder "$STAGE/dmg" \
        -ov -format UDZO \
        "$DMG" >/dev/null
fi

# --- PKG ---------------------------------------------------------------

echo "==> staging PKG"
clean_dir "$STAGE/pkg"
mkdir -p "$STAGE/pkg/Applications"
ditto "$APP" "$STAGE/pkg/Applications/$APP_NAME.app"

clean_dir "$STAGE/scripts"
cat > "$STAGE/scripts/postinstall" <<'POSTINSTALL'
#!/bin/bash
# Local ad-hoc releases are quarantined by Gatekeeper after download. Once the
# package has been approved by the user, remove that attribute from the app.
APP="/Applications/NezhaCyberDevToolKit.app"
xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true
exit 0
POSTINSTALL
chmod 755 "$STAGE/scripts/postinstall"

if [[ -f "$PKG" ]]; then
    rm -f "$PKG"
fi

echo "==> pkgbuild"
pkgbuild \
    --root "$STAGE/pkg" \
    --scripts "$STAGE/scripts" \
    --identifier "$BUNDLE_ID" \
    --version "$VERSION" \
    --install-location / \
    --ownership recommended \
    "$PKG" >/dev/null

# --- notes and checksums ----------------------------------------------

cat > "$OUT_DIR/INSTALL.md" <<EOF
# NezhaCyberDevToolKit $VERSION — local install

This is an ad hoc signed, universal build (Apple silicon + Intel) for macOS 13
or later. It was not signed with an Apple Developer ID and was not notarised,
because that requires an Apple Developer account and provisioning. As a result,
macOS will warn on the first launch after the file has been downloaded.

## DMG (recommended)

1. Open \`$APP_NAME-$VERSION.dmg\`. If macOS blocks the disk image, right-click
   it and choose **Open**.
2. Drag **$APP_NAME** onto the **Applications** folder.
3. Open it from Applications.
4. On the first launch, macOS may say it cannot verify the app. Use
   **right-click → Open → Open**, or run:

   \`\`\`bash
   xattr -dr com.apple.quarantine "/Applications/$APP_NAME.app"
   \`\`\`

If macOS says the app is damaged, the quarantine attribute is the usual cause;
run the command above and open it again.

## PKG

1. Right-click \`$APP_NAME-$VERSION.pkg\` and choose **Open** (the installer is
   unsigned too).
2. Install to Applications. The postinstall script removes the quarantine
   attribute from the installed app.
3. The app launches from Applications without the first-launch warning.

## Verify

Run this in the folder that contains the artifacts:

\`\`\`bash
shasum -a 256 --check SHA256SUMS.txt
\`\`\`

## What is included

- Universal \`$APP_NAME.app\` ($VERSION, build $BUILD_NUMBER)
- No network requests, no telemetry, no accounts.
- Requires macOS 13 Ventura or later.
- Bundle identifier: \`$BUNDLE_ID\`.

## Uninstall

Quit the menu bar app, then drag **$APP_NAME** from Applications to the Trash.
Configuration and audit data remain in:
\`~/.config/nezha-dev-toolkit\` and \`~/.local/share/nezha-dev-toolkit\`.

---

# 中文安装说明

这是 ad-hoc 签名、同时支持 Apple silicon 与 Intel 的本地发行版，要求 macOS 13
及以上。由于没有 Apple Developer ID 与公证，从网络下载后首次启动时 macOS 会
提示无法验证开发者。

## DMG（推荐）

1. 打开 \`$APP_NAME-$VERSION.dmg\`；如磁盘映像被拦截，右键选择 **打开**。
2. 把 **$APP_NAME** 拖到 **Applications**（应用程序）文件夹。
3. 从应用程序打开。
4. 首次启动如被拦截，右键点击应用 → **打开** → **打开**；或在终端执行：

   \`\`\`bash
   xattr -dr com.apple.quarantine "/Applications/$APP_NAME.app"
   \`\`\`

## PKG

1. 右键点击 \`$APP_NAME-$VERSION.pkg\`，选择 **打开**（安装包同样未签名）。
2. 安装到应用程序目录；安装后脚本会自动移除应用的隔离属性。
3. 之后可从应用程序直接启动，不再出现首次启动拦截。

## 卸载

退出菜单栏应用，把应用程序中的 **$APP_NAME** 拖到废纸篓。配置与审计数据仍保留在
\`~/.config/nezha-dev-toolkit\` 与 \`~/.local/share/nezha-dev-toolkit\`。
EOF

echo "==> checksums"
(
    cd "$OUT_DIR"
    shasum -a 256 "$(basename "$DMG")" "$(basename "$PKG")" > SHA256SUMS.txt
)

clean_dir "$STAGE"

echo
echo "Artifacts:"
ls -lh "$DMG" "$PKG" "$OUT_DIR/INSTALL.md" "$OUT_DIR/SHA256SUMS.txt"
echo
echo "Direct app: $APP"
echo "Signature (ad hoc, no notarisation):"
codesign -dv "$APP" 2>&1 | grep -E "Identifier|Signature|TeamIdentifier" || true
echo
echo "spctl rejects ad-hoc artifacts by design; the user approves the first"
echo "launch (or clears quarantine), and the PKG postinstall does it automatically."

#!/usr/bin/env bash
# Captures the documentation screenshots on a logged-in macOS desktop.
#
# The app is launched with `--screenshot session`, which renders the menu bar
# item, popover, System Activity and Settings windows in turn. The app writes a
# manifest with the on-screen rectangle of each surface, then waits while this
# script takes a single full-screen capture and crops that surface.
#
# Requirements: a graphical session, the built .app bundle, ImageMagick
# (`magick`) for cropping and permission to capture the screen for the calling
# terminal. Screenshots are bilingual: pass `--only en` or `--only zh`.
#
# Usage: ./scripts/screenshots.sh [--skip-build] [--only en|zh]

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/dist/NezhaCyberDevToolKit.app"
OUT="$ROOT/docs/assets/screenshots"
BUNDLE_ID="dev.nezha.cyber.devtoolkit"
MODES=(statusbar popover agents hardware activity settings)

SKIP_BUILD=0
ONLY=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --skip-build) SKIP_BUILD=1 ;;
        --only) ONLY="${2:-}"; shift ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
    shift
done

if ! command -v magick >/dev/null 2>&1; then
    echo "ImageMagick (magick) is required to crop screenshots: brew install imagemagick" >&2
    exit 1
fi

if [[ "$SKIP_BUILD" -eq 0 ]]; then
    "$ROOT/scripts/build-app.sh"
fi

if [[ ! -d "$APP" ]]; then
    echo "Missing $APP. Run scripts/build-app.sh first." >&2
    exit 1
fi

mkdir -p "$OUT"

quit_app() {
    pkill -f "NezhaCyberDevToolKit.app/Contents/MacOS" >/dev/null 2>&1 || true
    rm -f /tmp/nezha-screenshot-request.json
    sleep 0.6
}

geom_for() { # manifest, full png, margin, [bottom margin] -> WxH+X+Y
    python3 - "$1" "$2" "$3" "${4:-$3}" <<'PY'
import json
import re
import subprocess
import sys

manifest_path, image_path, margin, bottom = (
    sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4])
)
with open(manifest_path) as handle:
    manifest = json.load(handle)

info = subprocess.check_output(["sips", "-g", "pixelWidth", "-g", "pixelHeight", image_path]).decode()
pixel_width = int(re.search(r"pixelWidth: (\d+)", info).group(1))
scale = pixel_width / manifest["screenWidth"]

if manifest["mode"] == "statusbar":
    item = manifest["statusItem"]
    if margin == 0:  # whole menu bar
        x = 0
        y = 0
        w = pixel_width
        h = (item["height"] + 2) * scale
    else:  # detail crop around the status item
        x = (item["x"] - margin) * scale
        y = 0
        w = (item["width"] + margin * 2) * scale
        h = item["height"] * scale + 2
else:
    rect = manifest["window"]
    x = (rect["x"] - margin) * scale
    y = (rect["y"] - margin) * scale
    w = (rect["width"] + margin * 2) * scale
    h = (rect["height"] + margin + bottom) * scale

x = max(0, int(round(x)))
y = max(0, int(round(y)))
w = min(int(round(w)), pixel_width - x)
info = subprocess.check_output(["sips", "-g", "pixelHeight", image_path]).decode()
pixel_height = int(re.search(r"pixelHeight: (\d+)", info).group(1))
h = min(int(round(h)), pixel_height - y)
print(f"{w}x{h}+{x}+{y}")
PY
}

wait_for() { # path, seconds
    local path="$1" limit="$2" waited=0
    while [[ ! -f "$path" ]]; do
        sleep 0.25
        waited=$((waited + 1))
        if [[ $waited -gt $((limit * 4)) ]]; then
            echo "Timed out waiting for $path" >&2
            return 1
        fi
    done
}

capture_language() { # lang
    local lang="$1"
    local dir="$ROOT/.build/screenshot-$lang"
    rm -rf "$dir"
    mkdir -p "$dir"

    quit_app
    echo "==> Launching $lang screenshot session"
    python3 - "$dir" "$lang" > /tmp/nezha-screenshot-request.json <<'PY'
import json
import sys

print(json.dumps({"mode": "session", "directory": sys.argv[1], "language": sys.argv[2]}))
PY
    open -n "$APP"

    for mode in "${MODES[@]}"; do
        wait_for "$dir/$mode.ready" 180
        sleep 0.6
        screencapture -x "$dir/full.png"
        case "$mode" in
            statusbar)
                local main_geom detail_geom
                main_geom="$(geom_for "$dir/$mode.json" "$dir/full.png" 0)"
                detail_geom="$(geom_for "$dir/$mode.json" "$dir/full.png" 6)"
                magick "$dir/full.png" -crop "$main_geom" +repage "$OUT/menu-bar-$lang.png"
                magick "$dir/full.png" -crop "$detail_geom" +repage "$OUT/status-item-$lang.png"
                ;;
            popover)
                magick "$dir/full.png" -crop "$(geom_for "$dir/$mode.json" "$dir/full.png" 32)" +repage "$OUT/popover-$lang.png"
                ;;
            agents)
                magick "$dir/full.png" -crop "$(geom_for "$dir/$mode.json" "$dir/full.png" 48)" +repage "$OUT/agents-$lang.png"
                ;;
            hardware)
                # The Hardware panel is tall enough to sit just above the Dock,
                # so it is cropped with a thin bottom margin to keep the Dock
                # and its badges out of the documentation image.
                magick "$dir/full.png" -crop "$(geom_for "$dir/$mode.json" "$dir/full.png" 48 8)" +repage "$OUT/hardware-$lang.png"
                ;;
            activity)
                magick "$dir/full.png" -crop "$(geom_for "$dir/$mode.json" "$dir/full.png" 48)" +repage "$OUT/system-activity-$lang.png"
                ;;
            settings)
                magick "$dir/full.png" -crop "$(geom_for "$dir/$mode.json" "$dir/full.png" 48)" +repage "$OUT/settings-$lang.png"
                ;;
        esac
        echo "    captured $mode"
        touch "$dir/$mode.done"
    done

    wait_for "$dir/session.done" 60 || true
    quit_app
    rm -rf "$dir"
}

for lang in ${ONLY:-en zh}; do
    capture_language "$lang"
done

echo
echo "Screenshots written to $OUT"
sips -g pixelWidth -g pixelHeight "$OUT"/*.png 2>/dev/null | grep -E "pixel|png" || true

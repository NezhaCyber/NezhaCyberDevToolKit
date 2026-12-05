<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/brand/wordmark-dark.png">
  <img src="docs/assets/brand/wordmark-light.png" width="460" alt="NezhaCyberDevToolKit">
</picture>

# NezhaCyberDevToolKit

**A native macOS menu bar utility for inspecting and reclaiming developer cache space.**

A dark navy tile with a mint-to-azure **N** monogram — the mark is also drawn as a
template glyph in the menu bar, so the app is recognisable at 18 × 18 points.

[![macOS 13+](https://img.shields.io/badge/macOS-13%2B-000000?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![SwiftUI](https://img.shields.io/badge/SwiftUI-AppKit-0A84FF?style=flat-square)](https://developer.apple.com/xcode/swiftui/)
[![License](https://img.shields.io/badge/License-MIT-2F855A?style=flat-square)](LICENSE)
[![Local only](https://img.shields.io/badge/local--only-no%20telemetry-4A5568?style=flat-square)](#privacy)
[![English / 中文](https://img.shields.io/badge/English%20%2F%20%E4%B8%AD%E6%96%87-4A5568?style=flat-square)](README.zh-CN.md)
[![CI](https://github.com/NezhaCyber/NezhaCyberDevToolKit/actions/workflows/ci.yml/badge.svg)](https://github.com/NezhaCyber/NezhaCyberDevToolKit/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/NezhaCyber/NezhaCyberDevToolKit?style=flat-square&color=2F855A)](https://github.com/NezhaCyber/NezhaCyberDevToolKit/releases)
[![Docs](https://img.shields.io/badge/Docs-HTML%20%2B%20screenshots-0A84FF?style=flat-square)](docs/index.html)
[![Author](https://img.shields.io/badge/author-ctkqiang-0A84FF?style=flat-square&logo=github&logoColor=white)](https://github.com/ctkqiang)

<sub>English · [简体中文](README.zh-CN.md) · [Documentation site](docs/index.html)</sub>

</div>

---

## Overview

The app lives in the macOS menu bar and reports the space that developer caches can release without touching source code. Each global cache, build artifact and APK is presented as its own row with an exact path, physical size, last modification time, safety tier and a dedicated **Clean** action.

There is no "clean everything" command. The application targets the toolchains developers actually use, follows macOS storage conventions and keeps an audit trail of every removal. Coverage includes AI/ML model caches, language package managers and a small, explicit set of shared system caches that require administrator authentication.

It removes **on-disk** caches only. It does not purge RAM, logs, credentials, browser cookies, Trash or other sensitive application data.

## Features

- **Menu bar summary** — a custom 18 pt **N** template glyph, a monospaced reclaimable total, an animated determinate scanning ring, a localised tooltip and an accessibility label. Clicking opens the popover; right-clicking opens a menu with the current total, item count and refresh age.
- **Granular cleanup** — one row per cache or artifact. Safe Cache, Rebuild Required and Caution tiers are shown inline.
- **Native interaction** — an AppKit status item and `NSPopover`, an AI Tools status window, SwiftUI content, system accent color, automatic light/dark appearance, Reduce Motion support, native confirmation controls and animated totals.
- **Live system dashboard** — CPU, memory and storage gauges show used versus total, percentages, sparkline history and exact tooltips at the top of the popover.
- **Hardware telemetry** — a dedicated window samples HID die sensors (CPU/PMU, GPU/PMU2, NAND, battery), fan RPM through `AppleSMC`, chip power in watts from IOReport (CPU, GPU, ANE, DRAM), IOAccelerator utilization, per-core load, battery health and full machine identity every two seconds, locally.
- **System activity** — a dedicated window lists the top CPU and memory processes plus every detected browser (Chrome, Firefox, Safari, Edge, Brave, Arc, Opera, Vivaldi and Chromium), including running state, process count, CPU and memory.
- **Configurable monitoring** — choose real-time, 5, 15, 30 or 50 minutes, or 1 hour. Monitoring runs only while the popover or System Activity window is open.
- **Visible progress** — each scan reports completed providers, total providers and items found; cleanup, APK sweeping and administrator authorization each show their own busy state.
- **Exact values** — sizes are labelled as allocated disk bytes in decimal units. Hovering a size shows the exact byte count, file count and modification timestamp; section headers include item counts and totals.
- **Flutter APK sweeper** — aggregated `.apk` discovery inside `build/` directories across workspace roots, with a file list and a single sweep action.
- **Broader language coverage** — Python (pip, uv, Poetry, Conda), Rust (Cargo, rustup), Java (Maven, Ivy, JetBrains), .NET (NuGet), C/C++ (ccache, sccache) alongside Flutter, Xcode, Android, Node.js, Go, Ruby and PHP.
- **AI/ML caches** — Hugging Face hub and datasets, PyTorch, Keras, Ollama, LM Studio, Whisper, MLX and Cursor/Windsurf caches. Model credentials and access tokens are excluded from every target.
- **AI tool status** — detects Claude Code, OpenCode, Antigravity CLI, Qwen Code, Gemini CLI, Codex CLI, GitHub Copilot CLI, Aider, Cursor Agent, Doubao, WorkBuddy and DeepSeek Harness. The AI Tools window shows installed/running state, live process memory and cache totals, with a Clean button for each cache folder. Skills, MCP servers, plugins, sessions and configuration are never cleanup targets.
- **Administrator-gated system caches** — a fixed list of shared caches is available, but only after macOS administrator authentication. These rows are always permanent, never Trash.
- **Process awareness** — Xcode, Android Studio, Gradle, Docker, Flutter and AI runtime processes are detected before their caches are touched.
- **Trash by default** — `FileManager.trashItem` unless permanent deletion is explicitly selected.
- **Audit log** — every success, refusal and failure is appended to a rotating local log.
- **Bilingual** — English and Simplified Chinese, following the system language or selectable in Settings.
- **Local-first** — no accounts, no telemetry, no network requests and no third-party packages.

## The menu bar

<div align="center">
<img src="docs/assets/screenshots/status-item-en.png" width="208" alt="NezhaCyberDevToolKit status item">
<img src="docs/assets/screenshots/menu-bar-en.png" width="100%" alt="NezhaCyberDevToolKit in the macOS menu bar">
</div>

The status item is the whole product surface for most of the day, so it is
treated as a first-class view rather than an SF Symbol with a number beside it.

| State | Icon | Text | Tooltip |
|-------|------|------|---------|
| Idle | 18 pt **N** monogram, rendered as a template image at 2× | Reclaimable total from `show_size_in_menu_bar`, e.g. `30.8 GB` | Summary, exact allocated bytes, item count and last scan age |
| Scanning | Determinate progress ring, updated as providers finish | Previous total, or `…` until the first result | `Scanning 6 of 15 providers`, items found so far |
| No results | **N** glyph | `0 B` | No cache targets found |
| Icon only | **N** glyph | hidden | Same tooltip and accessibility label |

Right-clicking the item opens a menu whose header repeats the current total and
the scan age, followed by Rescan, System Activity, Settings, Open full window and
Quit. The glyph, title, tooltip and accessibility label are all localised; the
template image follows light/dark menu bar appearance and the selected state
automatically.

## AI tools

<div align="center">
<img src="docs/assets/screenshots/agents-en.png" width="560" alt="AI Tools window">
</div>

The AI Tools window is a live status board for AI coding tools on the Mac. It
detects Claude Code, OpenCode, Antigravity CLI, Qwen Code, Gemini CLI, Codex
CLI, GitHub Copilot CLI, Aider, Cursor Agent, Doubao, WorkBuddy and DeepSeek
Harness, then reports whether each one is installed or running, its current RSS
memory across matching processes and helpers, and the allocated size of its
cache folders.

- Each cache folder has its own **Clean cache** button and confirmation; the
  same rows appear in the popover behind the **AI Tools** filter.
- Process snapshots refresh every five seconds while the window is open.
- Only explicit cache folders are registered. Skills, MCP server definitions,
  plugins, sessions, conversation history, attachments and configuration are
  never cleanup targets.
- The path guard adds a second layer by refusing any path containing `skills`,
  `mcp`, `plugins` or `extensions`, and by protecting Claude projects, Gemini
  config, and DeepSeek Harness profiles/sessions/attachments.

## Hardware

<div align="center">
<img src="docs/assets/screenshots/hardware-en.png" width="860" alt="Hardware window: temperatures, fans, SoC power, per-core load, GPU, memory and battery">
</div>

**Hardware** opens from the thermometer button in the popover header, from the
status item menu, or from the full window. It is a technical read-out, not a
summary: every value is sampled in-process every two seconds, with no helper
daemon and no `powermetrics` subprocess.

| Source | Metrics |
|--------|---------|
| `IOHIDEventSystemClient` (usage page `0xFF00`) | every `PMU`/`PMU2` die sensor, `NAND` channels, gas-gauge battery temperature — 30+ sensors on a MacBook Pro |
| `IOReport` "Energy Model" (private, loaded with `dlopen`) | CPU package, GPU, ANE, DRAM and DCS power in watts plus the SoC total, converted from each channel's `mJ`/`uJ`/`nJ` unit over the sampling window |
| `IOAccelerator` `PerformanceStatistics` | device, renderer and tiler utilization, GPU memory in use and allocated |
| `AppleSmartBattery` | charge, health against design capacity, cycle count, voltage, current, power, adapter, cell temperature |
| `host_processor_info` + `sysctl` | per-core load with a primed tick baseline, load average, chip and P/E cluster counts, memory, compressed memory, swap, kernel and build |
| `system_profiler` | marketing model name, GPU core count, display resolution and refresh rate |

Fan RPM is the one metric macOS no longer hands to an unprivileged process: on
Apple silicon the `AppleSMC` user client answers `kIOReturnNotPrivileged`
(`0xe00002c7`) for key reads, so `FNum`/`F0Ac` are unreachable without root.
**Read fan RPM** therefore asks macOS for a single authorized read — the app
re-executes its own binary with `--smc-fan-probe` through
`osascript … with administrator privileges`, prints the fan keys as JSON and
exits. The helper only reads; nothing is written to the SMC.

- Temperatures are grouped by sensor family and coloured by threshold; the raw
  list of every HID sensor is shown below the summary cards.
- Power is unprivileged and local: the same Energy Model counters
  `powermetrics` uses, read through the private framework's C API.
- Missing hardware degrades to "Unavailable" instead of an error: Intel Macs,
  virtual machines and fanless Macs simply show fewer rows.
- Everything is read-only. Nothing is sampled, stored or transmitted while the
  window is closed.

## Supported toolchains

| Toolchain | Global locations | Per-project artifacts |
|-----------|------------------|-----------------------|
| **Flutter / Dart** | `~/.pub-cache`, Flutter SDK `bin/cache` | `build/`, `.dart_tool/`, APK outputs |
| **Xcode / Swift** | DerivedData, Archives, iOS DeviceSupport, simulator caches, `com.apple.dt.Xcode`, CocoaPods caches and spec repos, SwiftPM cache | — |
| **Android / Gradle** | Gradle caches, wrapper dists, daemon logs, Android Studio caches and logs, Android build caches, SDK system images and NDK | Gradle module `build/` directories |
| **Node.js** | npm, pnpm, Yarn, Bun caches, Playwright and Puppeteer browsers | `node_modules/` |
| **Go** | `GOMODCACHE`, `GOCACHE` | — |
| **Python** | pip, uv, Poetry, Conda package caches | — |
| **Rust** | Cargo registry/source/git caches, rustup downloads | — |
| **Java / JVM** | Maven local repository, Ivy cache, JetBrains caches | — |
| **.NET** | NuGet global packages and HTTP cache | — |
| **C / C++** | ccache and sccache | — |
| **AI / ML** | Hugging Face hub/datasets, PyTorch, Keras, Ollama models, LM Studio, Whisper, MLX, Cursor/Windsurf caches | — |
| **AI coding tools** | Claude Code, OpenCode, Antigravity CLI, Qwen, Gemini, Codex, Copilot, Aider, Cursor Agent, Doubao, WorkBuddy, DeepSeek Harness — status, process memory and cache folders | — |
| **System** | Fixed shared-cache allowlist under `/Library` (requires administrator authentication) | — |
| **Docker** | `Docker.raw`, Colima/Lima/Rancher Desktop VM disks (inspect-only), build cache, dangling/unused images, stopped containers; volumes are inspect-only | — |
| **Ruby** | gem home, Bundler cache, Homebrew download cache | `vendor/bundle/` |
| **PHP / Laravel** | Composer caches | `vendor/`, `bootstrap/cache/` |

Safety tiers:

| Tier | Meaning |
|------|---------|
| **Safe Cache** | Regenerated automatically or safely re-downloaded; no project knowledge is lost. |
| **Rebuild Required** | Rebuilt on the next build or install; may consume time and bandwidth. |
| **Caution** | Archives, NDK/emulator images, model downloads or release artifacts. Review before cleaning. |

System/shared caches are shown with a lock indicator. Selecting Clean opens a confirmation that explicitly states macOS will request administrator authentication and that Trash is bypassed. Canceling the authorization leaves the target untouched.


### APK sweeper

The APK card aggregates every `*.apk` found beneath a `build/` directory in the configured workspace roots. It reports the APK count, project count and total size, can reveal the complete file list, and removes only those APK files. Source files, lockfiles, Gradle configuration and iOS projects are never touched.

## Interface

<div align="center">
<img src="docs/assets/screenshots/popover-en.png" width="430" alt="Popover, English">
<img src="docs/assets/screenshots/system-activity-en.png" width="560" alt="System Activity, English">
</div>

<div align="center">
<img src="docs/assets/screenshots/settings-en.png" width="430" alt="Settings, English">
<img src="docs/assets/screenshots/popover-zh.png" width="430" alt="面板，中文">
</div>

The screenshots above are generated from the running app, not mockups. The
status item, popover, AI Tools, Hardware, System Activity and Settings surfaces
are captured at 2× against a neutral backdrop by `scripts/screenshots.sh`; the app exposes a
small, deterministic `--screenshot session` harness so the documentation can be
regenerated after any UI change. Simplified Chinese variants live beside the
English files in `docs/assets/screenshots/`.

- 440 × 620 pt popover with a native `NSPopover` presentation.
- Custom `N` status glyph drawn with `NSBezierPath`; the reclaimable total sits beside it in a monospaced-digit font.
- Native titlebars on Settings, System Activity and Overview; the popover keeps the system glass but adds a light adaptive tint for contrast, so it stays readable over dark and light desktops.
- Semantic label colors and the macOS accent color; no custom brand color in the product chrome.
- Animated size totals, row insertion/removal, disclosure of the APK list and inline confirmation states.
- Settings window with workspace roots, exclusions, deletion mode, process guard, language and audit access.
- Branding and product attribution appear only in **About** and the credits of this repository; the menu bar icon is the only brand mark shown in normal use.

## Architecture

```mermaid
flowchart LR
    Status[NSStatusItem + NSPopover] --> UI[SwiftUI popover]
    UI --> Model[AppModel · MainActor]
    Model --> Runner[ScanRunner · TaskGroup]
    Runner --> Providers[Ecosystem providers]
    Providers --> Sizer[BlockSizer · lstat / st_blocks]
    Providers --> CLI[docker · go env · brew --cache]
    Providers --> Workspace[Workspace project + APK walk]
    Model --> Cleaner[CleanEngine]
    Cleaner --> Guard[PathGuard · canonical allowlist]
    Cleaner --> Trash[FileManager.trashItem]
    Cleaner --> Permanent[FileManager.removeItem]
    Cleaner --> Audit[cleanup.log]
    Config[config.toml] --> Model
    Model --> Status
```

```
Sources/NezhaCyberDevToolKit/
├── AppMain.swift                  @main entry, accessory activation policy
├── App/
│   ├── AppDelegate.swift          status item, windows, activation policy
│   ├── AppModel.swift             state, scanning, cleanup and settings bindings
│   ├── MenuBarController.swift    NSStatusItem, popover, context menu
│   ├── StatusBar.swift            menu bar presentation and template glyphs
│   └── ScreenshotMode.swift       documentation screenshot harness + backdrop
├── Models/Models.swift            ecosystems, safety tiers, targets, receipts
├── Core/
│   ├── AppPaths.swift             config and state locations
│   ├── Config.swift               TOML reader/writer and ConfigStore
│   ├── Localization.swift         typed English/中文 string table
│   ├── Formatters.swift           size and relative-time formatting
│   └── CommandRunner.swift        bounded subprocess execution and process watch
├── Scanner/
│   ├── BlockSizer.swift           APFS-aware allocated-size walker
│   ├── ScanSupport.swift          scan context, toolchain paths, target factory
│   ├── ProjectScanner.swift       workspace project discovery + APK finder
│   ├── AgentCatalog.swift         AI tool detection, caches and memory samples
│   └── Providers/                 Flutter, Android, Xcode, Node, Go, Docker, Ruby/PHP
├── Cleaner/
│   ├── PathGuard.swift            canonical allowlist, blocklist, symlink and .git rules
│   ├── CleanEngine.swift          Trash/permanent deletion, Docker prune, APK sweep
│   └── AuditLog.swift             rotating TSV audit trail
└── UI/                            popover, AI tools, APK card, rows, settings, theme

scripts/
├── build-app.sh                   release .app bundle, ad-hoc signature
├── generate-icons.sh              SVG brand masters -> PNG + AppIcon.icns
├── generate_xcodeproj.rb          regenerate the Xcode project
└── screenshots.sh                 bilingual documentation screenshots

docs/
├── index.html                     bilingual documentation site
├── ARCHITECTURE.md                runtime and deletion invariants
└── assets/                        brand masters, screenshots, styles
```

The Xcode project, app product, repository and Swift package share the name `NezhaCyberDevToolKit`.

Detailed measurement, concurrency and deletion invariants are documented in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). The security policy is in [SECURITY.md](SECURITY.md).

### Physical size

`BlockSizer` walks each target with `lstat(2)` and sums `st_blocks * 512`. Sparse files and Docker images report allocated space, hard links are deduplicated by `(st_dev, st_ino)`, symbolic links are skipped, and entries on a different device are ignored. Directory walks are bounded to avoid runaway scans.

Scan providers run concurrently and publish results as they finish.

## Testing

```bash
swift build --build-tests
swift test
```

The suite covers allocated-size walks, symlink and hard-link handling, path
guard rules including the privileged allowlist, TOML configuration, cleanup
receipts and audit rotation, APK discovery, AI/language cache discovery,
Docker size parsing, administrator authorization cancellation and bounded
subprocess execution. Docker CLI behavior is verified against a live daemon
when available; tests do not require Docker. The GitHub
Actions workflow in `.github/workflows/ci.yml` runs the SwiftPM build, the
SwiftPM tests and an unsigned Xcode Debug build on macOS.

UI behavior is verified manually against real scans and re-checked with the
screenshot harness. There is no automated UI test target: the popover depends
on the window server, system materials and accessibility settings.

## Safety model


1. **Canonical path** — `lstat` verifies the target, then the path is resolved with symlinks and standardized.
2. **Allowlist** — a target must live under a known global cache root (including AI, language and editor caches), or under a configured workspace root and inside an approved artifact component (`node_modules`, `build`, `DerivedData`, `.dart_tool`, `.gradle`, `vendor`, `.pub-cache`, `Pods`, `bootstrap/cache`). APKs must end in `.apk` and sit below `build/`.
3. **Blocklist** — `/`, `/System`, `/Applications`, `/Library`, `/usr`, `/bin`, `/sbin`, `/etc`, `/var`, `/private`, `/opt`, `/Users`, the home directory, and sensitive home folders such as `Desktop`, `Documents`, `Downloads`, `.ssh`, `.gnupg`, `.aws`, `~/Library/Keychains`, `~/Library/Messages`, `~/Library/Mail`, `~/Library/Safari` and `~/Library/Mobile Documents` are refused. A target may not be a workspace root or its ancestor.
4. **Symlink protection** — symlinks are rejected as targets and skipped during sizing and deletion.
5. **Git protection** — any path component named `.git` is refused; a directory containing `.git` is treated as a repository root and refused.
6. **Process awareness** — running developer tools produce a warning; enabling the strict guard turns warnings into refusals.
7. **Trash first** — permanent deletion is opt-in; confirmations always show the exact byte count and method.
8. **Administrator path** — shared system caches use a separate fixed allowlist and invoke `/usr/bin/osascript` to obtain the native macOS administrator prompt. The shell command is static; the canonical path is passed through AppleScript `quoted form`, and control characters are rejected. The operation is always permanent.
9. **Audit** — successes, refusals and failures are recorded in `~/.local/share/nezha-dev-toolkit/cleanup.log`, rotated at 1 MiB.

Docker actions are limited to `docker builder prune -f`, `docker image prune -f`, `docker image prune -a -f` (unused images) and `docker container prune -f` (stopped containers). Volumes, running containers and in-use images are never touched; volumes, VM disk images and `Docker.raw` are inspect-only. NezhaCyberDevToolKit also detects Colima, Lima and Rancher Desktop VM disk images so a large runtime disk is visible even when Docker Desktop is not the active context. The Docker section shows the daemon state when it is unreachable.

> NezhaCyberDevToolKit is intentionally **not sandboxed**: reading `~/Library`, `~/.gradle`, SDK directories and arbitrary workspace roots requires broad file access. Local builds are ad-hoc signed. Mac App Store distribution would require security-scoped bookmarks and a different storage layer.

## Install a release

Published releases contain an ad-hoc signed universal macOS app (Apple silicon
and Intel) as both a drag-to-Applications **DMG** and a **PKG** installer, plus
`SHA256SUMS.txt` and bilingual `INSTALL.md`. Download the latest release from
[GitHub Releases](https://github.com/NezhaCyber/NezhaCyberDevToolKit/releases):

```bash
cd ~/Downloads
shasum -a 256 --check SHA256SUMS.txt
open NezhaCyberDevToolKit-1.1.0.dmg
# or: open NezhaCyberDevToolKit-1.1.0.pkg
```

For the DMG, drag the app to Applications and right-click → **Open** on the
first launch. The PKG is installed by right-clicking it and choosing Open; its
postinstall clears quarantine after the installer is approved.

The app has no Dock icon. Look for the **N** mark and the reclaimable total in
the menu bar. Removing the quarantine attribute is only needed for downloaded
builds because the release is signed ad hoc, without an Apple Developer ID.

### Local DMG / PKG (no Apple account)

For handing the app to someone without an Apple Developer account, build a
local release folder containing a drag-to-Applications DMG, a PKG installer, a
checksum file and bilingual install notes:

```bash
./scripts/package-release.sh
```

Artifacts land in `dist/release/`:

```
NezhaCyberDevToolKit-1.1.0.dmg
NezhaCyberDevToolKit-1.1.0.pkg
SHA256SUMS.txt
INSTALL.md
```

The app is universal and ad hoc signed; the DMG and PKG are not Developer ID
signed or notarised. On first launch after a download, macOS will ask the user
to confirm: right-click → **Open**, or run
`xattr -dr com.apple.quarantine /Applications/NezhaCyberDevToolKit.app`. The PKG
postinstall removes the quarantine attribute after the user approves the
installer. A locally built app (`dist/NezhaCyberDevToolKit.app`) has no
quarantine and can be opened directly.

## Build and run

### Requirements

| Requirement | Version |
|-------------|---------|
| macOS | 13 Ventura or later |
| Xcode | 15+ recommended (Swift 5.9+); Command Line Tools work with SwiftPM |
| Apple Developer account | Not required for local builds |
| Third-party dependencies | None |

Tested on macOS 26.7 with Xcode 27.2. Deployment target: macOS 13.0.

### Xcode

```bash
git clone git@github.com:NezhaCyber/NezhaCyberDevToolKit.git
cd NezhaCyberDevToolKit
open NezhaCyberDevToolKit.xcodeproj
```

1. Select the **NezhaCyberDevToolKit** target → **Signing & Capabilities**.
2. Leave **Team** empty and choose **Sign to Run Locally** (the project uses `CODE_SIGN_IDENTITY = "-"`).
3. Press **⌘R**. NezhaCyberDevToolKit has no Dock icon; it appears in the menu bar.

After adding or moving Swift files, regenerate the project:

```bash
gem install xcodeproj
ruby scripts/generate_xcodeproj.rb
```

### Swift Package Manager

```bash
swift run
swift build -c release
swift test
```

To produce a signed `.app` bundle:

```bash
./scripts/build-app.sh
open dist/NezhaCyberDevToolKit.app
```

`CONFIG`, `VERSION` and `BUILD_NUMBER` override the defaults.

### Running without a paid Apple Developer account

Local builds use an ad-hoc signature and need no team, provisioning profile or notarisation. Gatekeeper only blocks bundles downloaded from the internet. If you move `dist/NezhaCyberDevToolKit.app` to another Mac, right-click → **Open**, or clear the quarantine flag:

```bash
xattr -dr com.apple.quarantine /Applications/NezhaCyberDevToolKit.app
```

### Permissions

- Scanning `~/Desktop` triggers the standard folder-access prompt.
- Some protected directories may require **Full Disk Access**. Unreadable folders are skipped.
- No network permission is requested or used.

## Configuration

`~/.config/nezha-dev-toolkit/config.toml` is created when settings are first changed:

```toml
# NezhaCyberDevToolKit configuration

workspace_roots = ["~/Projects", "~/Developer", "~/Code", "~/Desktop"]
exclusions = []
deletion_method = "trash"          # trash | permanent
auto_clean_safe_caches = false
strict_process_guard = false
language = "system"                # system | english | chinese
rescan_on_open = true
pin_popover = false
show_size_in_menu_bar = true
monitor_interval = "realtime"   # realtime | fiveMinutes | fifteenMinutes | thirtyMinutes | fiftyMinutes | oneHour
```

Workspace roots and exclusions are expanded and deduplicated at scan time; exclusions match case-insensitive path prefixes.

## Audit log

`~/.local/share/nezha-dev-toolkit/cleanup.log`, tab-separated:

```
2026-12-04T23:40:12+08:00	permanent	target	ok	4821389824	/Users/you/Library/Developer/Xcode/DerivedData/MyApp-abc	DerivedData · MyApp
2026-12-04T23:41:03+08:00	trash	apk	ok	14913712	/Users/you/Projects/shop/build/app/outputs/flutter-apk/app-release.apk	project=shop
```

Columns: timestamp · mode · action (`target`, `apk`, `docker`) · outcome · bytes · path · note. The log rotates to `cleanup.log.1` at 1 MiB.

## Privacy

- No network requests, telemetry or accounts.
- Local subprocesses only: `go env`, `brew --cache`, `docker info`, `docker system df`, `docker * prune`, `ps` for process warnings, and `osascript` only when the user authorizes a shared system cache deletion.
- Configuration and audit data remain under the user's home directory.
- No third-party Swift packages.

## Known limitations

- Xcode's internal DerivedData caches (`ModuleCache.noindex`, `SDKStatCaches.noindex`, and similar) are filtered from the project list. Custom `-derivedDataPath` locations are not inspected.
- APK discovery only walks `build/` directories under configured workspace roots.
- Process detection is heuristic and depends on `ps` command lines.
- Docker support requires a reachable local daemon and CLI for cache actions. Volumes are never pruned; unused image cleanup can require re-pulling images. VM disk images are inspect-only because deleting them would destroy the container runtime's state.
- Shared system caches are a curated list; there is no blanket `/Library/Caches` wipe.
- AI model caches can be large and may require re-downloading models or datasets.
- RAM, logs, credentials, browser cookies and Trash are intentionally out of scope for cleanup; the dashboard only reads memory and storage telemetry.
- Browser detection is based on known application names and process trees; browsers launched from renamed binaries or unusual bundles may not be attributed correctly.
- CPU and memory sampling use public host statistics and `ps`; GPU and energy metrics are not collected.
- The app has no scheduler or background watcher.
- It is not sandboxed; Mac App Store distribution would require security-scoped bookmarks.
- Validation and deletion are not atomic against a concurrent local process; see [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Continuous integration and releases

Two workflows keep the repository cheap to run and honest about what ships.

**`ci.yml`** runs on pushes to `main` and on pull requests, with a concurrency
group that cancels superseded runs and `paths-ignore` for documentation-only
changes. It builds the Swift package with tests, runs `swift test` and performs
an unsigned Xcode Debug build — three checks in one job, on one macOS runner.

**`release.yml`** is the only workflow that publishes: it runs on `v*` tags
(and manual dispatch), validates that the tag matches `MARKETING_VERSION`, then
uses `scripts/package-release.sh` to build a universal app, a branded
drag-to-Applications DMG and a PKG installer. It mounts and verifies the DMG,
verifies the PKG payload and postinstall, checks both `arm64`/`x86_64` slices
and the checksums, and publishes the DMG, PKG, `SHA256SUMS.txt` and
`INSTALL.md` with `gh release create` against the built-in `GITHUB_TOKEN`. No
third-party release actions are used, and no release workflow runs on ordinary
pushes.

`scripts/watch-actions.sh --once` prints the latest runs and exits non-zero on
a failure; without `--once` it keeps polling. It needs an authenticated `gh`
(`gh auth login`) and is the quickest way to watch a release without leaving a
terminal open on the Actions page.

```bash
git tag -a v1.1.0 -m "NezhaCyberDevToolKit 1.1.0"
git push origin v1.1.0
```

The release job is idempotent: an existing release for the tag is skipped
rather than rebuilt, so a re-run cannot produce duplicate assets or burn
minutes.

## Status

The current implementation covers the menu bar application, the custom status
bar presentation (monogram, determinate scanning ring, localised tooltip and
right-click summary), sixteen providers (fifteen toolchains plus AI tool
status and cache discovery), the APK sweeper, guarded cleanup, Trash/permanent
modes, rotating audit logging, process warnings, bilingual UI with automatic
appearance, animated transitions and Reduce Motion support. The AI Tools window
reports installed/running AI coding tools, their process memory and cache
folders while protecting skills, MCP servers, plugins, sessions and
configuration. The test suite contains 55 XCTest cases and the Xcode project
builds without third-party dependencies. Documentation screenshots are
generated by the app itself and live in `docs/assets/screenshots`.

## Credits

Developed by **哪吒网络安全 (NezhaCyber)** — [@ctkqiang](https://github.com/ctkqiang).
Product branding is deliberately limited to the About screen, the menu bar mark
referenced above, and this credits section.

The brand assets in `docs/assets/brand/` are vector-first: `app-icon.svg`,
`mark.svg`, `wordmark-light.svg`, `wordmark-dark.svg`,
`social-preview.svg` and `dmg-background.svg`. `scripts/generate-icons.sh`
renders the PNG sizes and `Resources/AppIcon.icns` from those masters with `rsvg-convert` and
`iconutil`; the generated files are committed so builds need no extra tools.

## License

[MIT](LICENSE) © 2027 哪吒网络安全 (NezhaCyber).

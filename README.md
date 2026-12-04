<div align="center">

# 哪吒开发者工具箱 · NezhaCyberDevToolKit

**A native macOS menu bar cache manager for developers who refuse to break their toolchain to reclaim a few gigabytes.**

[![macOS](https://img.shields.io/badge/macOS-13%2B-111111?style=for-the-badge&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-5.9%2B-F05138?style=for-the-badge&logo=swift&logoColor=white)](https://swift.org)
[![SwiftUI](https://img.shields.io/badge/SwiftUI-AppKit-0A84FF?style=for-the-badge&logo=swift&logoColor=white)](https://developer.apple.com/xcode/swiftui/)
[![License](https://img.shields.io/badge/License-MIT-22C55E?style=for-the-badge)](LICENSE)
[![Local only](https://img.shields.io/badge/Local--only-no%20telemetry-EA580C?style=for-the-badge&logo=shield&logoColor=white)](#privacy)
[![Bilingual](https://img.shields.io/badge/English%20%2F%20%E4%B8%AD%E6%96%87-7C3AED?style=for-the-badge&logo=translate&logoColor=white)](README.zh-CN.md)

<sub>English · [简体中文](README.zh-CN.md)</sub>

> 不认命，就是我的命。 — 哪吒

</div>

---

## Why this exists

Every "cleaner" on the market sells the same button: **Clean All**. For a developer machine that button is a foot-gun. It removes a global package cache while a build is running, deletes an Xcode Archive that still carries release symbols, or drags an entire project folder into a shredder because someone typed `~`.

NezhaCyberDevToolKit takes the opposite position:

- **No global wipe.** Every cache, build folder and APK is its own row with its own path, size, age, safety tier and `Clean` button.
- **The menu bar is the dashboard.** The status bar shows the reclaimable total at a glance. One click opens a 440 × 620 popover; a separate expanded window is there when you want more room.
- **Knows your toolchains.** Flutter/Dart, Xcode, Android Studio/Gradle, Node.js, Go, Docker, Ruby and PHP/Laravel are scanned from their real global and per-project locations.
- **Recoverable by default.** Moves to the macOS Trash unless you deliberately switch to permanent deletion.
- **Auditable.** Every removal lands in `~/.local/share/nezha-dev-toolkit/cleanup.log`.

---

## What it tracks

| Ecosystem | Locations inspected | Default tier |
|-----------|---------------------|--------------|
| **Flutter / Dart** | `~/.pub-cache`, the Flutter SDK `bin/cache`, per-project `build/` and `.dart_tool/` | Rebuild required |
| **Xcode** | every folder under `~/Library/Developer/Xcode/DerivedData` (project name read from `info.plist`), `Archives`, `iOS DeviceSupport`, simulator caches, `com.apple.dt.Xcode`, CocoaPods caches and spec repos | Safe → Caution |
| **Android / Gradle** | `~/.gradle/caches`, `~/.gradle/wrapper/dists`, `~/.gradle/daemon`, `~/Library/Caches/Google/AndroidStudio*`, `~/Library/Logs/Google/AndroidStudio*`, `~/.android/build-cache`, `~/.android/cache`, SDK `system-images` and `ndk` | Safe → Caution |
| **Node.js** | `~/.npm`, `~/Library/Caches/pnpm`, `~/Library/Caches/Yarn`, `~/.yarn/berry/cache`, `~/.bun/install/cache`, every detected `node_modules` | Safe / Rebuild |
| **Go** | `GOMODCACHE` (or `~/go/pkg/mod/cache`) and `GOCACHE` (or `~/Library/Caches/go-build`) | Rebuild / Safe |
| **Docker** | `Docker.raw` disk image footprint plus `docker system df` for build cache, dangling images and stopped containers | Rebuild / Inspect |
| **Ruby** | `~/.gem`, `~/.bundle/cache`, Homebrew download cache, per-project `vendor/bundle` | Safe / Rebuild |
| **PHP / Laravel** | `~/Library/Caches/composer`, `~/.composer/cache`, per-project `vendor` and `bootstrap/cache` | Safe / Rebuild |

Safety tiers shown in the UI:

| Tier | Meaning |
|------|---------|
| **Safe Cache** | Redownloadable or regenerated automatically; no project knowledge is lost. |
| **Rebuild Required** | Removed data is rebuilt on the next build/install, which may take time and bandwidth. |
| **Caution** | Contains archives, NDK/emulator images or release artifacts. Read twice. |

### Flutter APK sweeper

The hero card at the top of the popover aggregates every `*.apk` found **inside a `build/` directory** across your workspace roots:

- total APK count, number of projects and combined size;
- per-file list with project label, abbreviated path, size and a delete button;
- **Sweep All APKs** with an inline confirmation.

It never touches `android/`, `ios/`, `lib/`, lockfiles, Gradle files or any file outside `build/`. Use **View List** to inspect before sweeping.

---

## Screens & interaction

- **Status bar item** — a template-rendered 乾坤圈/flame glyph plus the reclaimable total (`34.2 GB`). Left click toggles the popover; right click opens Rescan / Settings / Expand / Quit.
- **Popover** — 440 × 620 pt, translucent, auto light/dark, anchored below the icon with `NSPopover`. It dismisses on outside click and can be pinned.
- **Header** — total reclaimable, rescan spinner, pin, expand, settings.
- **Filters** — All, Flutter, Xcode, Android, Node, Go, Docker, Ruby/PHP, compact enough that every filter stays visible.
- **Search** — instant path/project filtering.
- **Rows** — ecosystem badge, title, safety tag, truncated path (hover for the full path), physical size with tabular figures, last-modified age, per-row Clean button with inline confirmation.
- **Settings window** — workspace roots, exclusions, Trash vs permanent, safe-cache auto-clean, strict process guard, rescan-on-open, menu bar size, language, log/config access.
- **Appearance** — every colour is an `NSColor` dynamic provider, so light/dark switches with the system. No manual theme toggle is needed.
- **Language** — English and 简体中文, either following the system or forced in Settings.

---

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
│   ├── AppModel.swift             @MainActor state, scanning, cleaning, settings bindings
│   └── MenuBarController.swift    NSStatusItem, popover, context menu, icon drawing
├── Models/Models.swift            ecosystems, tiers, targets, receipts
├── Core/
│   ├── AppPaths.swift             ~/.config and ~/.local/share locations
│   ├── Config.swift               TOML writer/reader, ConfigStore
│   ├── Localization.swift         typed EN/中文 string table
│   ├── Formatters.swift           size/age formatting, process habits
│   └── CommandRunner.swift        bounded subprocess execution, PATH discovery, process watch
├── Scanner/
│   ├── BlockSizer.swift           APFS-aware allocated-size walker
│   ├── ScanSupport.swift          scan context, toolchain paths, target factory
│   ├── ProjectScanner.swift       workspace project discovery + APK finder
│   └── Providers/                 flutter, android, xcode, node, go, docker, ruby/php
├── Cleaner/
│   ├── PathGuard.swift            canonical allowlist, blocklist, symlink and .git rules
│   ├── CleanEngine.swift          trash/permanent deletion, Docker prune, APK sweep
│   └── AuditLog.swift             rotating TSV audit trail
└── UI/                            popover chrome, APK card, rows, settings, theme
```

### Physical size, not logical size

`BlockSizer` walks each target with `lstat(2)` and sums `st_blocks * 512`. Consequences:

- sparse files and Docker disk images report their **allocated** footprint, not their apparent length;
- hard links are de-duplicated by `(st_dev, st_ino)`;
- symbolic links are skipped, never traversed;
- entries on a different `st_dev` are skipped, so APFS firmlinks and mounted volumes cannot be double-counted;
- directory contents use a bounded walk (1.5M entries, no symlink cycles).

The scanner runs providers concurrently; a target's row appears as soon as its provider returns.

### Scanning boundaries

Workspace roots default to `~/Projects`, `~/Developer`, `~/Code` and `~/Desktop`. Project discovery stops at depth 4 and skips dependency/build trees (`node_modules`, `build`, `Pods`, `.git`, `DerivedData`, `vendor`, `.dart_tool`, …). The APK finder walks deeper but prunes the same heavy directories and only descends into `build/` once per project.

---

## Safety model

Cleaning is the only destructive operation, and it never trusts the path handed to it.

1. **Canonical path** — `lstat` verifies the target is a real directory (or a regular `.apk`), then the path is resolved with symlinks and standardized before checks.
2. **Allowlist** — the canonical path must be inside a known global cache root (npm, Gradle, DerivedData, Pub, Go, Composer, …), or inside a configured workspace root and under an approved artifact component: `node_modules`, `build`, `DerivedData`, `.dart_tool`, `.gradle`, `vendor`, `.pub-cache`, `Pods`, or `bootstrap/cache`. APKs must additionally end in `.apk` and sit under a `build` component.
3. **Blocklist** — `/`, `/System`, `/Applications`, `/Library`, `/usr`, `/bin`, `/sbin`, `/etc`, `/var`, `/private`, `/opt`, `/Users`, the home folder itself, and `Desktop`, `Documents`, `Downloads`, `.ssh`, `.gnupg`, `.aws`, `~/Library/Keychains`, `~/Library/Messages`, `~/Library/Mail`, `~/Library/Safari`, `~/Library/Mobile Documents` are refused. The target can never be a workspace root or its ancestor.
4. **Symlink protection** — symlinks are rejected as targets and skipped while sizing and deleting. A symlinked child can never pull the cleaner outside the allowed folder.
5. **`.git` protection** — any path component named `.git` is refused, and a directory that directly contains `.git` is treated as a repository root and refused.
6. **Process awareness** — Xcode, Xcode build, Android Studio, Gradle daemon, Docker Desktop and Flutter build processes are detected with `ps`. Rows show a warning; "Block cleanup while developer tools run" makes it a hard refusal.
7. **Trash first** — `FileManager.trashItem` by default. Permanent deletion is opt-in in Settings, and the confirmation always shows the exact bytes and method.
8. **Audit** — every attempt (ok, refused, failed) is appended to a size-capped log with rotation to `cleanup.log.1`.

Docker actions are deliberately narrow: `docker builder prune -f` and `docker image prune -f`. Volumes, running containers and images in use are never touched. `Docker.raw` is inspect-only.

> The app is intentionally **not sandboxed**. Reading `~/Library`, `~/.gradle`, SDK directories and arbitrary workspace roots is incompatible with the App Sandbox without asking the user to re-authorise every folder. Builds are ad-hoc signed and local. If you need Mac App Store distribution, the storage layer would have to move to security-scoped bookmarks.

---

## Build & run

### Requirements

| Requirement | Version |
|-------------|---------|
| macOS | 13 Ventura or newer |
| Xcode | 15+ recommended (Swift 5.9+). Command Line Tools can also build via SwiftPM. |
| Apple Developer account | **Not required** for local builds |
| Dependencies | None |

Tested on macOS 26.7 with Xcode 27.2; deployment target is macOS 13.0.

### Xcode (recommended)

```bash
git clone git@github.com:NezhaCyber/NezhaCyberDevToolKit.git
cd NezhaCyberDevToolKit
open NezhaCyberDevToolKit.xcodeproj
```

1. Select the `NezhaCyberDevToolKit` target → **Signing & Capabilities**.
2. Leave **Team** empty and set **Signing Certificate** to **Sign to Run Locally** (the project already uses `CODE_SIGN_IDENTITY = "-"`).
3. Press **⌘R**. The app has no Dock icon by design; look for the flame item in the menu bar.

The project is generated from the same source tree used by SwiftPM. After adding or moving Swift files, regenerate it with:

```bash
gem install xcodeproj   # once
ruby scripts/generate_xcodeproj.rb
```

### Swift Package Manager

```bash
swift run                       # debug, menu bar item appears
swift build -c release
swift test                      # 31 unit tests
```

To produce a double-clickable, ad-hoc signed bundle:

```bash
./scripts/build-app.sh
open dist/NezhaCyberDevToolKit.app
```

`CONFIG`, `VERSION` and `BUILD_NUMBER` environment variables override the defaults.

### Running without a paid Apple Developer account

Local builds are signed with `-` (ad-hoc) and need no provisioning profile, no team and no notarisation. Gatekeeper only complains when a bundle is downloaded from the internet, not when you build it yourself. If you copy `dist/NezhaCyberDevToolKit.app` to another Mac, either right-click → **Open**, or clear the quarantine flag:

```bash
xattr -dr com.apple.quarantine /Applications/NezhaCyberDevToolKit.app
```

### Permissions

- Scanning `~/Desktop` triggers the standard macOS folder-access prompt.
- Some protected directories may be unreadable without **Full Disk Access** (System Settings → Privacy & Security). Unreadable folders are skipped, not fatal.
- No network permission is requested or used.

---

## Configuration

`~/.config/nezha-dev-toolkit/config.toml` is created on first settings change:

```toml
# NezhaCyberDevToolKit · 哪吒开发者工具箱
# Paths may use ~. Edit while the app is stopped, or use Settings.

workspace_roots = ["~/Projects", "~/Developer", "~/Code", "~/Desktop"]
exclusions = []
deletion_method = "trash"          # trash | permanent
auto_clean_safe_caches = false
strict_process_guard = false
language = "system"                # system | english | chinese
rescan_on_open = true
pin_popover = false
show_size_in_menu_bar = true
```

Workspace roots and exclusions are expanded and de-duplicated at scan time. Exclusions are compared case-insensitively as path prefixes.

## Audit log

`~/.local/share/nezha-dev-toolkit/cleanup.log`, tab-separated:

```
2026-12-04T23:40:12+08:00	permanent	target	ok	4821389824	/Users/you/Library/Developer/Xcode/DerivedData/MyApp-abc	DerivedData · MyApp
2026-12-04T23:41:03+08:00	trash	apk	ok	14913712	/Users/you/Projects/shop/build/app/outputs/flutter-apk/app-release.apk	project=shop
2026-12-04T23:42:18+08:00	permanent	target	refused	0	/Users/you/Projects/shop	Refused: protected path ...
```

Columns: timestamp · mode · action (`target`, `apk`, `docker`) · outcome · bytes · path · note. The file rotates to `cleanup.log.1` at 1 MiB.

## Privacy

- Zero network requests, zero telemetry, zero accounts.
- The only subprocesses are local: `go env`, `brew --cache`, `docker info`, `docker system df`, `docker * prune`, and `ps` for process warnings.
- Configuration and logs stay under your home folder.
- No third-party Swift packages; the dependency graph is the macOS SDK.

## Status

The core is feature-complete for the scope above: menu bar integration, all eight ecosystem providers, the Flutter APK sweeper, per-row cleanup, Trash/permanent modes, path guard, audit log, process warnings, bilingual UI and automatic light/dark appearance. Manual QA is on macOS 26.7; automated coverage focuses on sizing, config, guard rails, cleanup and APK discovery.

Ideas for later: a scheduler for stale caches, `docker buildx` disk accounting, workspace bookmarks for sandboxed distribution, and a menu bar sparkline.

## License

[MIT](LICENSE) © 2026 NezhaCyber.

<div align="center">
<sub>Built with Swift, SwiftUI and a healthy distrust of “Clean All”.</sub>
</div>

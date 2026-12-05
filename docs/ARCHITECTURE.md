# NezhaCyberDevToolKit Architecture

This document describes the runtime model, the measurement and deletion
invariants, and the constraints that shaped the implementation. It is intended
for reviewers and maintainers rather than end users.

## Goals

The app answers one question: *what can be removed without touching source
code or an active toolchain?* The answer is presented per path, with a
measured footprint and a safety classification. There is deliberately no
"remove everything" command.

The application is a status-bar-only AppKit process. It has no network
entitlement, no account system and no third-party dependencies. Administrator-
owned caches are gated behind the system authorization prompt; there is no
bundled root helper or daemon.

## Runtime model

- `AppDelegate` installs an `NSStatusItem`, an `NSPopover`, an optional
  expanded `NSWindow` and an optional Settings window. The process runs with
  `NSApplication.ActivationPolicy.accessory`.
- `MenuBarController` owns the status item. `StatusBarPresentation` is a
  value type that derives the title, tooltip, accessibility label and menu
  summary from the model without touching AppKit; `StatusBarGlyph` renders the
  template monogram and the determinate scanning ring. This split keeps the
  menu bar wording testable while the AppKit layer stays a thin renderer.
- `AppModel` is a `@MainActor` observable object. It owns the persisted
  configuration, the current scan result, process warnings and cleanup state.
- A rescan builds a `ScanContext` off the main actor. `ScanRunner` starts the
  ecosystem providers in a `TaskGroup`; each provider performs blocking
  filesystem work on a cooperative worker. Providers cover Flutter, Xcode,
  Android, AI/ML, Node.js, Go, Python, Rust, Java/JVM, .NET, C/C++, Ruby, PHP,
  Docker and a fixed shared-system cache list.
- `AgentCacheScanner` is the sixteenth provider. It returns only the cache
  folders registered in `AgentCatalog`; a separate `AgentDetector` samples
  installed CLIs/apps and running process memory when the AI Tools window is
  open or after a scan. The two data sets are joined by `AgentCatalog.statuses`.
- Providers return `ScanBatch` values. The scan task collects them without
  touching published state. Each completed batch reports a `ScanProgress`
  with completed/total provider counts and items found, which drives the
  visible progress bar. When all providers finish, the result is
  de-duplicated, sorted and applied to the model in a single main-actor
  transaction. The previous result remains visible while a refresh is in
  progress, so the popover does not collapse and rebuild during a rescan.
- Cleanup runs in a detached task because directory removal and `trashItem`
  can block. UI state transitions happen on the main actor when the receipt
  returns.
- System monitoring is separate from cache scanning. `SystemSampler` is an
  actor that samples host CPU/memory/storage and reads `ps` output. Monitoring
  is reference-counted: it starts when the popover or expanded/activity window
  opens and stops when the last consumer closes. The refresh interval is
  configurable from 2 seconds (Real time) to 1 hour.

## Menu bar presentation

The status item is driven by two Combine pipelines: one for the derived
`menuBarTitle` plus configuration, scanning state and scan progress; another
for the target list plus the last scan timestamp. Both call
`refreshStatusItem()`, which rebuilds a `StatusBarPresentation` and applies it
in a single transaction (image, attributed title, tooltip, accessibility
label). Coalescing through the model means no view ever observes a half-updated
state.

Glass is deliberately not stacked: `NSPopover` and the native window titlebars
provide the system material, while the popover adds a single adaptive tint and
the utility windows use `windowBackgroundColor` with opaque cards. An earlier
revision placed an `NSVisualEffectView` inside the popover and under every
window, which doubled the blur and produced a flat gray wash on dark desktops.

`StatusBarGlyph` draws vector paths into a 36 × 36 px `NSBitmapImageRep` whose
logical size is 18 × 18 pt, then marks the `NSImage` as a template. AppKit tints
it for light and dark menu bars, the selected state and the menu item image.
The scanning ring is a full-circle track at 22% alpha plus a progress arc that
starts at −90°; the glyph is replaced on every `ScanProgress` update, so the
ring advances as providers finish rather than spinning independently.

The status item length remains `NSStatusItem.variableLength`; the title uses a
monospaced-digit system font at 11.5 pt and `imageHugsTitle` so the icon and
number form one optical unit. `show_size_in_menu_bar` hides the title but keeps
the tooltip and accessibility label intact.

## AI tools

`AgentCatalog` is the single registry for AI coding tools: Claude Code,
OpenCode, Antigravity CLI, Qwen Code, Gemini CLI, Codex CLI, GitHub Copilot CLI,
Aider, Cursor Agent, Doubao, WorkBuddy and DeepSeek Harness. Each definition
lists executable names, app bundles, install-data directories, process matching
tokens and an explicit set of cache folders. Only those cache folders become
`ScanTarget` values (ecosystem `.agent`); skills, MCP definitions, plugins,
sessions, conversation history, attachments and configuration are never
registered.

`AgentDetector` reads one `ps -axo pid=,rss=,args=` table, matches each tool's
tokens against the full command line, and sums RSS for matching CLI processes
and desktop helpers. `AppModel.refreshAgents()` joins those snapshots with the
latest measured cache targets and publishes `AgentStatus` values. The AI Tools
window refreshes the snapshot every five seconds while open; the same cache
targets are available in the main popover through the AI Tools filter.

The path guard applies a second, independent layer: `skills`, `mcp`, `plugins`
and `extensions` components are rejected, and the agent data roots
(`~/.claude/projects`, `~/.gemini/config`, `~/.dsh/profiles`, sessions,
attachments) are explicitly protected even if a future provider accidentally
adds them to the cache catalog.

## Measurement

`BlockSizer` performs a bounded depth-first walk using `lstat(2)` and sums
`st_blocks * 512` for regular files and directories. This is the allocated
size on disk, not `st_size`.

Rules:

- symbolic links are never followed and are not counted;
- hard links are counted once via `(st_dev, st_ino)`;
- entries whose `st_dev` differs from the root are ignored, so APFS firmlinks
  and mounted volumes cannot be double-counted;
- sockets and FIFOs are skipped;
- the walk is capped at 1.5 million entries to bound an adversarial or
  pathological tree;
- a provider measures targets concurrently, but each target is walked by one
  thread.

The size shown in a row is an estimate captured during the scan. Immediately
before deletion, `CleanEngine` measures the canonical target again and uses
that fresher number for the audit entry and the user-facing receipt. If the
fresh measurement is zero, the scan-sized value is retained as a fallback.

All displayed sizes are allocated bytes in decimal units (1 GB =
1,000,000,000 bytes), matching Finder's storage convention. Exact byte counts,
file counts and full modification timestamps are exposed through row tooltips;
section headers carry item counts plus totals. Docker rows are labelled as
`docker system df` reclaimables, not filesystem measurements.

## Deletion invariants

Deletion is the only destructive operation. `PathGuard` is the sole authority
for whether a path may be removed:

1. `lstat` must report a real directory, or a regular `.apk` file.
2. The path is resolved with `resolvingSymlinksInPath` and standardized.
3. The canonical path must match one of:
   - a known global cache root (fixed catalog plus toolchain-resolved Flutter,
     Android SDK, Go and Homebrew locations, AI/ML model caches, language
     package managers and editor caches);
   - a configured workspace root, with the relative path containing an
     approved artifact component (`node_modules`, `build`, `DerivedData`,
     `.dart_tool`, `.gradle`, `vendor`, `.pub-cache`, `Pods`) or
     `bootstrap/cache`.
   APKs additionally require a `.apk` extension and a `build` path component.
4. The canonical path must not be `/`, a protected system path, the home
   folder, a sensitive home subfolder, a workspace root, or an ancestor of a
   configured workspace root.
5. No path component may be `.git`; a directory that directly contains `.git`
   is treated as a repository root and refused.
6. A symbolic link is never a deletion target.

Docker actions bypass path deletion and invoke fixed commands only:
`docker builder prune -f`, `docker image prune -f`,
`docker image prune -a -f` for unused images and
`docker container prune -f` for stopped containers. Volumes, running
containers and in-use images are never removed. `Docker.raw` and volume
reclaimables are inspect-only.

### Privileged deletion

Administrator-owned shared caches are a separate, explicit list
(`CacheCatalog.systemCaches`): Homebrew, Playwright, Xcode, Android Studio,
CoreSimulator and shared Xcode DerivedData caches. A normal deletion may never
target `/Library`; the blocklist still applies to the regular path validator.

A target declared `requiresAdmin` goes through
`PathGuard.validatePrivilegedDeletion`, which accepts only canonical paths
inside one of those exact system roots, rejects symlinks and sensitive
components, and is re-run after sizing. `CleanEngine` then calls
`PrivilegedDelete`, which invokes `/usr/bin/osascript` with a static
AppleScript command:

```applescript
do shell script "/bin/rm -rf " & quoted form of "<path>" with administrator privileges
```

The path is AppleScript-literal escaped and passed through `quoted form`;
control characters, including newlines, are rejected. The system shows its
native administrator authentication dialog. Cancellation leaves the target
untouched and is audited as `refused`. Successful privileged deletions are
always recorded as `permanent`, regardless of the Trash setting. Using the
system prompt avoids shipping a privileged helper, but it is not a substitute
for a notarized SMAppService helper in a hardened distribution.

### Race conditions

There is no privileged daemon and no filesystem transaction that can make
path validation and removal atomic. A local process with write access to the
same directories could replace a validated path with a symlink between the
checks and `FileManager.removeItem`. The app reduces that surface by
re-validating the canonical path immediately before removal and by rejecting
symlink targets, but it does not claim to defend against a concurrent local
attacker. This is noted explicitly rather than hidden behind a generic
"secure" claim.

## Failure handling

- Unreadable directories are skipped; a single permission error does not fail
  a scan.
- Subprocesses run with a timeout. `CommandRunner` reads stdout and stderr
  concurrently to avoid pipe deadlocks, terminates on timeout, and escalates
  to `SIGKILL` if necessary.
- Trash failures are reported to the UI and written to the audit log. There is
  no silent fallback to permanent deletion.
- Administrator authorization cancellation is reported distinctly and audited
  as a refusal; no fallback deletion is attempted.
- Scan results are replaced only after a complete scan; a failed or cancelled
  scan does not discard the previous list. An empty completed scan replaces it
  with the empty state.
- The audit log records `ok`, `refused` and `failed` outcomes separately.

## System monitoring

The popover dashboard and System Activity window are driven by
`SystemSampler`, an actor that returns a `SystemSnapshot`:

- CPU usage comes from `host_statistics(HOST_CPU_LOAD_INFO)` deltas, with the
  number of logical cores reported separately.
- Memory usage comes from `host_statistics64(HOST_VM_INFO64)`. Used memory is
  the sum of active, wired and compressed pages; total is physical memory.
- Storage usage comes from `statfs("/")`: total blocks and available blocks on
  the boot volume.
- Process rows and browser attribution come from
  `ps -axo pid=,ppid=,pcpu=,pmem=,rss=,comm=`. Chromium helpers are included
  by process-tree descendants and helper-name prefixes; Safari includes WebKit
  processes while Safari is running.

Monitoring runs only while a consuming UI surface is visible. The interval is
persisted as `monitor_interval` in the TOML configuration. All sampling is
local; no process list, browser list or metric is transmitted.

## Hardware telemetry

The Hardware window is driven by `HardwareSampler`, an actor that returns a
`HardwareSnapshot` every two seconds while the window is visible. Nothing is
cached to disk and nothing leaves the machine.

- **Temperatures** come from `IOHIDEventSystemClient` services on usage page
  `0xFF00` usage `5`. Each matching service is asked for the temperature event
  (`kIOHIDEventTypeTemperature = 15`); sensors are grouped by name into CPU
  (`PMU`, `tdie`), GPU (`PMU2`), storage (`NAND`) and battery (gas gauge).
- **Fan RPM** is read from `AppleSMC` with the usual `SMCKeyData` struct
  method: `FNum`, then `F<i>Ac`, `F<i>Mn`, `F<i>Mx`, `F<i>Tg`. Current Apple
  silicon kernels answer `kIOReturnNotPrivileged` (`0xe00002c7`) to key reads
  from an unprivileged process, so the window offers an explicit
  **Read fan RPM** action that re-executes the app binary as root through
  `osascript … with administrator privileges`. The helper mode
  (`--smc-fan-probe`) never starts AppKit: it prints one JSON report and exits.
- **Power** comes from the private IOReport "Energy Model" channels. The dylib
  is opened with `dlopen("/usr/lib/libIOReport.dylib")` and every symbol is
  resolved with `dlsym`, so a missing or renamed API degrades to "unavailable"
  instead of failing to build. Each channel's `IOReportChannelUnit` label
  (`mJ`, `uJ`, `nJ`) converts the energy delta into watts over the elapsed
  window; CPU, GPU, ANE, DRAM and DCS are summed for the SoC total.
- **GPU** utilization, in-use and allocated memory come from the
  `IOAccelerator` service's `PerformanceStatistics` dictionary.
- **Battery** health, cycle count, voltage, current, adapter and cell
  temperature come from the `AppleSmartBattery` registry entry.
- **CPU load** uses `host_processor_info(PROCESSOR_CPU_LOAD_INFO)` tick deltas.
  The first sample primes the baseline and waits 250 ms, so the first painted
  frame already carries real numbers instead of zeros.
- **Identity** is a mix of `sysctl` (`hw.model`, `machdep.cpu.brand_string`,
  `hw.perflevel0/1.logicalcpu`, `kern.osversion`), `uname` and one
  `system_profiler -json SPHardwareDataType SPDisplaysDataType` call for the
  marketing model name, GPU core count and display resolution.

Intel Macs and virtual machines are handled by omission: any sensor that does
not exist is simply absent from the snapshot and the UI shows "Unavailable".

## Docker integration

Docker is optional. The scanner locates `Docker.raw`, Colima/Lima and Rancher
Desktop VM disk images and reports their allocated footprint as inspect-only
targets. If the CLI and daemon are reachable, it asks
`docker system df --format '{{json .}}'` for build cache, image, container and
volume reclaimables. Dangling images are measured with
`docker image ls --filter dangling=true`; the remainder of the image
reclaimable is exposed as unused images. Only the fixed prune commands above
are exposed. Volumes, VM disk images and running containers are never deleted.

## Concurrency and memory

- Provider work is limited to one task group; filesystem walks within a
  provider use `DispatchQueue.concurrentPerform` over independent targets.
- Published model state is mutated only on the main actor.
- No global mutable caches exist outside the audit lock and the subprocess
  output collector's lock.
- The scan result is a value snapshot; a rescan cannot mix partial batches
  into the displayed list.

## Tests

The repository ships XCTest coverage for block sizing, path guard behavior
(including the privileged system allowlist), TOML configuration, cleanup
receipts, audit rotation, APK and AI/language cache discovery, Docker size
parsing, authorization cancellation and bounded subprocess execution.
`StatusBarTests` covers the menu bar title, ellipsis state, progress clamping,
English and Chinese tooltips, accessibility wording and screenshot request
parsing. `AgentTests` covers the AI tool catalog, cache candidate generation,
skills/MCP protection and cache/status joining. The suite currently contains 55 tests. System monitoring is verified
manually against real Chrome, Safari and helper processes because the sampler
reads live host state. The CI workflow runs `swift build --build-tests`,
`swift test` and an unsigned Xcode Debug build on a macOS runner.

UI behavior is verified manually with real scans and can be re-checked with the
screenshot harness; there is no automated UI test target at this stage. The
absence is intentional: the popover depends on system appearance, materials,
accessibility settings and a window server.

## Documentation screenshots

`scripts/screenshots.sh` launches the built app with `--screenshot session`.
The app performs one scan, then presents six surfaces in order: the menu bar
item, the popover, AI Tools, Hardware, System Activity and Settings. After each
surface settles it writes a manifest with the on-screen rectangle in points plus
the backing scale, and waits for a `<mode>.done` marker. The shell takes a single full-screen
capture per surface and crops it with ImageMagick; a neutral `NSWindow`
backdrop is ordered above other applications' windows so the popover and
utility windows are not photographed over unrelated content. The app exits when
the `session.done` marker appears.

`open(1)` drops `--args` for this bundle on the current macOS release, so the
harness also accepts a short-lived JSON request at
`/tmp/nezha-screenshot-request.json`. The request is removed as soon as it is
read; normal launches never enter screenshot mode. Generated images are
committed under `docs/assets/screenshots/` in English and Simplified Chinese.

## Release pipeline

`ci.yml` uses a concurrency group, cancels superseded runs and ignores
documentation-only changes. It performs the SwiftPM build, the tests and an
unsigned Xcode Debug build in one job. `release.yml` is tag-driven
(`v*` plus manual dispatch), validates the tag against `MARKETING_VERSION`,
builds a universal bundle, DMG and PKG through `scripts/package-release.sh`,
mounts and verifies the DMG, verifies the PKG payload and postinstall, checks
both architecture slices and checksums, and publishes the DMG, PKG,
`SHA256SUMS.txt` and `INSTALL.md` with `gh release create` using the workflow
token. The job checks for an existing release first so re-runs are idempotent.
Only `actions/checkout` and an optional Homebrew `create-dmg` install are used;
ordinary pushes never consume release minutes.

`scripts/package-release.sh` produces the same app bundle locally for users who
do not have an Apple Developer account: a universal ad hoc signed `.app`, a
drag-to-Applications DMG with a branded background, and a PKG whose postinstall
script removes the quarantine attribute after the user approves the installer.
Neither the DMG nor the PKG is Developer ID signed or notarised; the first
launch confirmation is therefore expected and documented in the generated
`INSTALL.md`.

## Known limitations

- DerivedData is scanned per project folder. Xcode's internal
  `ModuleCache.noindex`, `SDKStatCaches.noindex` and similar directories are
  filtered out rather than presented as projects.
- A custom `-derivedDataPath` or `IDECustomDerivedDataLocation` is not
  discovered; only the standard `~/Library/Developer/Xcode/DerivedData` root.
- APK discovery is limited to directories named `build` under configured
  workspace roots; it deliberately does not search generated output elsewhere.
- Process detection is heuristic (`ps` command lines). A renamed binary or a
  remote build host is not detected.
- Browser attribution depends on known main process names and installed
  application paths. Renamed browsers or unusual wrappers may be missed.
- CPU and memory metrics come from public host statistics; GPU and energy
  metrics are not collected.
- Docker integration requires a reachable local daemon and the CLI on
  `PATH`/Homebrew locations.
- Shared system caches are a curated list; there is no blanket
  `/Library/Caches` wipe.
- AI model caches can be large; clearing them may require re-downloading
  models or datasets.
- RAM, logs, credentials, browser cookies and Trash are intentionally out of
  scope.
- There is no scheduler, event watcher or background daemon.
- The app is not sandboxed. Mac App Store distribution would require a
  different access model with security-scoped bookmarks.
- Path validation and deletion are not atomic against a hostile local process;
  see the race-condition note above.
- The screenshot harness needs a logged-in graphical session and Screen
  Recording permission for the calling terminal. It is documentation tooling,
  not part of the product's runtime.
- Release builds are ad hoc signed. Without a Developer ID certificate and
  notarisation, macOS Gatekeeper still requires removing the quarantine
  attribute on other machines.

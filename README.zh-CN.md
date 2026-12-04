<div align="center">

# 哪吒开发者工具箱 · NezhaCyberDevToolKit

**原生 macOS 菜单栏缓存管理器 —— 要空间，也要保住工具链。**

[![macOS](https://img.shields.io/badge/macOS-13%2B-111111?style=for-the-badge&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-5.9%2B-F05138?style=for-the-badge&logo=swift&logoColor=white)](https://swift.org)
[![SwiftUI](https://img.shields.io/badge/SwiftUI-AppKit-0A84FF?style=for-the-badge&logo=swift&logoColor=white)](https://developer.apple.com/xcode/swiftui/)
[![License](https://img.shields.io/badge/License-MIT-22C55E?style=for-the-badge)](LICENSE)
[![本地运行](https://img.shields.io/badge/%E6%9C%AC%E5%9C%B0%E8%BF%90%E8%A1%8C-%E6%97%A0%E8%81%94%E7%BD%91-EA580C?style=for-the-badge&logo=shield&logoColor=white)](#隐私)
[![双语](https://img.shields.io/badge/%E4%B8%AD%E6%96%87%20%2F%20English-7C3AED?style=for-the-badge&logo=translate&logoColor=white)](README.md)

<sub>[English](README.md) · 简体中文</sub>

> 不认命，就是我的命。 —— 哪吒

</div>

---

## 为什么写这个工具

市面上的清理软件几乎都只提供一个按钮：**全部清理**。对开发机而言，这是最容易出事的设计：构建进行时删掉全局包缓存、把还带着发布符号表的 Xcode Archive 一起清空、甚至因为手滑把整个工程目录送进粉碎机。

哪吒开发者工具箱走另一条路：

- **没有全局清理。** 每个缓存、构建产物和 APK 都是独立一行：路径、大小、修改时间、安全分级和右侧 `清理` 按钮。
- **菜单栏即仪表盘。** 状态栏直接显示可回收空间，点击打开 440 × 620 的悬浮面板；需要更强操作空间时再打开完整窗口。
- **认识你的工具链。** 覆盖 Flutter/Dart、Xcode、Android Studio/Gradle、Node.js、Go、Docker、Ruby 与 PHP/Laravel 的全局缓存和工程内产物。
- **默认可恢复。** 默认移入 macOS 废纸篓，只有主动切换后才永久删除。
- **全程留痕。** 每次清理写入 `~/.local/share/nezha-dev-toolkit/cleanup.log`。

---

## 识别范围

| 生态 | 扫描位置 | 默认分级 |
|------|----------|----------|
| **Flutter / Dart** | `~/.pub-cache`、Flutter SDK `bin/cache`、每个工程的 `build/` 与 `.dart_tool/` | 需重新构建 |
| **Xcode** | `~/Library/Developer/Xcode/DerivedData` 下每个工程（读取 `info.plist` 得到工程名）、`Archives`、`iOS DeviceSupport`、模拟器缓存、`com.apple.dt.Xcode`、CocoaPods 缓存与 spec 仓库 | 安全 → 谨慎 |
| **Android / Gradle** | `~/.gradle/caches`、`~/.gradle/wrapper/dists`、`~/.gradle/daemon`、`~/Library/Caches/Google/AndroidStudio*`、`~/Library/Logs/Google/AndroidStudio*`、`~/.android/build-cache`、`~/.android/cache`、SDK `system-images` 与 `ndk` | 安全 → 谨慎 |
| **Node.js** | `~/.npm`、`~/Library/Caches/pnpm`、`~/Library/Caches/Yarn`、`~/.yarn/berry/cache`、`~/.bun/install/cache`，以及扫描到的 `node_modules` | 安全 / 重新构建 |
| **Go** | `GOMODCACHE`（或 `~/go/pkg/mod/cache`）与 `GOCACHE`（或 `~/Library/Caches/go-build`） | 重新构建 / 安全 |
| **Docker** | `Docker.raw` 实际占用，以及 `docker system df` 的构建缓存、悬空镜像、已停止容器 | 重新构建 / 仅查看 |
| **Ruby** | `~/.gem`、`~/.bundle/cache`、Homebrew 下载缓存、工程内 `vendor/bundle` | 安全 / 重新构建 |
| **PHP / Laravel** | `~/Library/Caches/composer`、`~/.composer/cache`、工程内 `vendor` 与 `bootstrap/cache` | 安全 / 重新构建 |

界面中的安全分级：

| 分级 | 含义 |
|------|------|
| **安全缓存** | 可重新下载或自动重建，不损失工程信息。 |
| **需重新构建** | 下一次构建/安装会重建，可能消耗时间和带宽。 |
| **谨慎操作** | 包含归档、NDK/模拟器镜像或发布产物，动手前请确认。 |

### Flutter APK 一键清理

面板顶部的醒目标签卡汇总工作区中所有 **位于 `build/` 目录内** 的 `*.apk`：

- APK 总数、涉及工程数与合计大小；
- 展开列表显示每个 APK 的工程、缩写路径、大小与单文件删除按钮；
- **一键清理 APK**，带内联二次确认。

不会动 `android/`、`ios/`、`lib/`、锁文件、Gradle 配置或 `build/` 以外的任何文件。清理前可先用 **查看列表** 核对。

---

## 界面与交互

- **状态栏图标**：程序绘制的乾坤圈/火焰模板图标，附可回收大小（如 `34.2 GB`）。左键开关面板，右键打开重扫 / 设置 / 展开 / 退出菜单。
- **悬浮面板**：440 × 620 pt，半透明，自动明暗，通过 `NSPopover` 锚定在图标下方；点击外部自动收起，可固定。
- **顶部**：可回收总量、扫描状态、固定、展开、设置。
- **筛选**：全部、Flutter、Xcode、Android、Node、Go、Docker、Ruby/PHP，紧凑排布，所有筛选均可见。
- **搜索**：按工程名或路径即时筛选。
- **列表行**：生态徽章、标题、安全标签、截断路径（悬停看全路径）、等宽数字大小、最后修改时间、右侧 `清理` 按钮与内联确认。
- **设置窗口**：工作区目录、排除目录、废纸篓/永久删除、安全缓存免确认、工具运行时阻止清理、打开时重扫、菜单栏大小显示、语言、日志与配置入口。
- **外观**：所有颜色均为 `NSColor` 动态颜色，自动跟随 macOS 明暗模式，无需手动切换。
- **语言**：English 与简体中文，可跟随系统或手动指定。

---

## 架构

```mermaid
flowchart LR
    Status[NSStatusItem + NSPopover] --> UI[SwiftUI 面板]
    UI --> Model[AppModel · MainActor]
    Model --> Runner[ScanRunner · TaskGroup]
    Runner --> Providers[各生态扫描器]
    Providers --> Sizer[BlockSizer · lstat / st_blocks]
    Providers --> CLI[docker · go env · brew --cache]
    Providers --> Workspace[工程与 APK 遍历]
    Model --> Cleaner[CleanEngine]
    Cleaner --> Guard[PathGuard · 规范化白名单]
    Cleaner --> Trash[FileManager.trashItem]
    Cleaner --> Permanent[FileManager.removeItem]
    Cleaner --> Audit[cleanup.log]
    Config[config.toml] --> Model
    Model --> Status
```

```
Sources/NezhaCyberDevToolKit/
├── AppMain.swift                  @main 入口，访问策略设为配件模式
├── App/
│   ├── AppDelegate.swift          状态项、窗口、激活策略
│   ├── AppModel.swift             @MainActor 状态、扫描、清理、设置绑定
│   └── MenuBarController.swift    NSStatusItem、弹窗、右键菜单、图标绘制
├── Models/Models.swift            生态、分级、目标、回执
├── Core/
│   ├── AppPaths.swift             配置与状态目录
│   ├── Config.swift               TOML 读写与 ConfigStore
│   ├── Localization.swift         有类型的中英文字符串表
│   ├── Formatters.swift           大小/时间格式化、进程类型
│   └── CommandRunner.swift        带超时的子进程、PATH 查找、进程监测
├── Scanner/
│   ├── BlockSizer.swift           按块统计的目录遍历
│   ├── ScanSupport.swift          扫描上下文、工具链路径、目标构建
│   ├── ProjectScanner.swift       工作区工程发现与 APK 查找
│   └── Providers/                 flutter、android、xcode、node、go、docker、ruby/php
├── Cleaner/
│   ├── PathGuard.swift            规范化白名单、黑名单、符号链接与 .git 规则
│   ├── CleanEngine.swift          废纸篓/永久删除、Docker prune、APK 批量清理
│   └── AuditLog.swift             可轮转的 TSV 审计日志
└── UI/                            面板框架、APK 卡片、列表行、设置、主题
```

### 以物理占用为准

`BlockSizer` 用 `lstat(2)` 遍历并累加 `st_blocks * 512`：

- APFS 稀疏文件、Docker 磁盘镜像按 **实际分配** 统计，不会被表观长度虚高；
- 硬链接按 `(st_dev, st_ino)` 去重；
- 符号链接直接跳过，绝不跟随；
- `st_dev` 不同的条目跳过，APFS firmlink 与挂载卷不会被重复计算；
- 目录遍历有上限（150 万条目）并避免符号链接成环。

各扫描器并发执行，某个提供者返回后对应内容立即出现在面板中。

### 扫描边界

工作区默认是 `~/Projects`、`~/Developer`、`~/Code`、`~/Desktop`。工程发现最多下探 4 层，并跳过依赖/构建目录（`node_modules`、`build`、`Pods`、`.git`、`DerivedData`、`vendor`、`.dart_tool` 等）。APK 查找会更深，但同样剪枝，并且每个 `build/` 只进入一次。

---

## 安全模型

清理是唯一的破坏性操作，并且不信任传进来的路径。

1. **规范化路径**：先 `lstat` 确认是真实目录（或普通 `.apk` 文件），再解析符号链接、标准化路径，然后做检查。
2. **白名单**：规范化后的路径必须位于已知全局缓存根目录（npm、Gradle、DerivedData、Pub、Go、Composer 等），或位于配置的工作区内且包含受认可的产物目录名：`node_modules`、`build`、`DerivedData`、`.dart_tool`、`.gradle`、`vendor`、`.pub-cache`、`Pods`、`bootstrap/cache`。APK 还必须是 `.apk` 且位于 `build` 路径下。
3. **黑名单**：禁止 `/`、`/System`、`/Applications`、`/Library`、`/usr`、`/bin`、`/sbin`、`/etc`、`/var`、`/private`、`/opt`、`/Users`、用户主目录本身，以及 `Desktop`、`Documents`、`Downloads`、`.ssh`、`.gnupg`、`.aws`、`~/Library/Keychains`、`~/Library/Messages`、`~/Library/Mail`、`~/Library/Safari`、`~/Library/Mobile Documents`。目标也不能是工作区根目录或其祖先。
4. **符号链接保护**：目标本身是符号链接直接拒绝；统计与删除过程中也跳过符号链接，避免被工程里的软链带到白名单之外。
5. **`.git` 保护**：路径中任何一段名为 `.git` 都拒绝；直接包含 `.git` 的目录视为仓库根并拒绝。
6. **进程感知**：通过 `ps` 识别 Xcode、xcodebuild、Android Studio、Gradle 守护进程、Docker Desktop、Flutter 构建进程。行内显示警告；开启“工具运行时阻止清理”后会直接拒绝。
7. **废纸篓优先**：默认 `FileManager.trashItem`。永久删除需在设置中主动开启，确认条始终显示精确字节与删除方式。
8. **审计**：每次成功、拒绝或失败都会追加到有大小上限的日志，达到 1 MiB 后轮转为 `cleanup.log.1`。

Docker 只提供两个窄操作：`docker builder prune -f` 与 `docker image prune -f`。卷、运行中的容器和正在使用的镜像不会被触碰；`Docker.raw` 仅展示，不可删除。

> 应用刻意 **不启用 App Sandbox**：要读取 `~/Library`、`~/.gradle`、SDK 与任意工作区，沙盒模式必须让用户逐个目录重新授权。本项目采用本地 ad-hoc 签名。若未来上架 Mac App Store，存储层需改用安全作用域书签。

---

## 构建与运行

### 环境要求

| 项目 | 版本 |
|------|------|
| macOS | 13 Ventura 及以上 |
| Xcode | 建议 15+（Swift 5.9+），纯命令行工具也可通过 SwiftPM 构建 |
| Apple 开发者账号 | 本地运行 **不需要** |
| 第三方依赖 | 无 |

已在 macOS 26.7 + Xcode 27.2 验证；部署目标为 macOS 13.0。

### Xcode（推荐）

```bash
git clone git@github.com:NezhaCyber/NezhaCyberDevToolKit.git
cd NezhaCyberDevToolKit
open NezhaCyberDevToolKit.xcodeproj
```

1. 选择 `NezhaCyberDevToolKit` target → **Signing & Capabilities**。
2. **Team** 留空，**Signing Certificate** 选 **Sign to Run Locally**（工程已设置 `CODE_SIGN_IDENTITY = "-"`）。
3. 按 **⌘R**。应用没有 Dock 图标，请到菜单栏找火焰图标。

工程与 SwiftPM 共用同一份源码。新增或移动 Swift 文件后，可重新生成工程：

```bash
gem install xcodeproj   # 仅需一次
ruby scripts/generate_xcodeproj.rb
```

### Swift Package Manager

```bash
swift run                       # 调试运行，菜单栏出现图标
swift build -c release
swift test                      # 31 个单元测试
```

生成可双击运行、ad-hoc 签名的 `.app`：

```bash
./scripts/build-app.sh
open dist/NezhaCyberDevToolKit.app
```

可用 `CONFIG`、`VERSION`、`BUILD_NUMBER` 环境变量覆盖默认值。

### 没有付费 Apple 开发者账号时如何运行

本地构建使用 `-`（ad-hoc）签名，不需要描述文件、团队或公证。Gatekeeper 只会在“从网络下载”的包上拦截，自己构建的包不会。把 `dist/NezhaCyberDevToolKit.app` 拷贝到其他 Mac 时，可右键 → **打开**，或执行：

```bash
xattr -dr com.apple.quarantine /Applications/NezhaCyberDevToolKit.app
```

### 权限

- 扫描 `~/Desktop` 会触发 macOS 的标准文件夹访问提示。
- 部分受保护目录需要 **完全磁盘访问权限**（系统设置 → 隐私与安全性）。无法读取的目录会被跳过，不会导致扫描失败。
- 不申请、不使用任何网络权限。

---

## 配置

`~/.config/nezha-dev-toolkit/config.toml` 会在首次修改设置时生成：

```toml
# NezhaCyberDevToolKit · 哪吒开发者工具箱
# 路径可使用 ~。可在应用退出后编辑，或直接使用设置界面。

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

工作区与排除目录会在扫描时展开并去重；排除项按路径前缀、不区分大小写比较。

## 审计日志

`~/.local/share/nezha-dev-toolkit/cleanup.log`，制表符分隔：

```
2026-12-04T23:40:12+08:00	permanent	target	ok	4821389824	/Users/you/Library/Developer/Xcode/DerivedData/MyApp-abc	DerivedData · MyApp
2026-12-04T23:41:03+08:00	trash	apk	ok	14913712	/Users/you/Projects/shop/build/app/outputs/flutter-apk/app-release.apk	project=shop
2026-12-04T23:42:18+08:00	permanent	target	refused	0	/Users/you/Projects/shop	Refused: protected path ...
```

列依次为：时间 · 方式 · 动作（`target`、`apk`、`docker`）· 结果 · 字节 · 路径 · 备注。超过 1 MiB 轮转为 `cleanup.log.1`。

## 隐私

- 零网络请求、零遥测、零账号。
- 仅调用本地子进程：`go env`、`brew --cache`、`docker info`、`docker system df`、`docker * prune`，以及用于进程提示的 `ps`。
- 配置与日志全部留在用户主目录。
- 无任何第三方 Swift 依赖，只链接 macOS SDK。

## 状态

当前范围已完整实现：菜单栏集成、八类生态扫描、Flutter APK 一键清理、逐行清理、废纸篓/永久删除、路径守卫、审计日志、进程提示、中英双语和自动明暗外观。人工验证在 macOS 26.7 上完成；自动化测试覆盖大小统计、配置、安全守卫、清理与 APK 发现。

后续可做：陈旧缓存定时提醒、`docker buildx` 空间核算、沙盒发行所需的工作区书签、菜单栏曲线图。

## 许可证

[MIT](LICENSE) © 2026 NezhaCyber。

<div align="center">
<sub>用 Swift、SwiftUI，以及对“全部清理”的天然不信任构建。</sub>
</div>

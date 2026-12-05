<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/brand/wordmark-dark.png">
  <img src="docs/assets/brand/wordmark-light.png" width="460" alt="NezhaCyberDevToolKit">
</picture>

# NezhaCyberDevToolKit

**原生 macOS 菜单栏开发者缓存管理工具。**

深海军蓝圆角底、薄荷绿到蔚蓝渐变的 **N** 字标；同一字形也会以 18 pt
模板图标出现在菜单栏，因此应用在菜单栏也能被一眼认出。

[![macOS 13+](https://img.shields.io/badge/macOS-13%2B-000000?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![SwiftUI](https://img.shields.io/badge/SwiftUI-AppKit-0A84FF?style=flat-square)](https://developer.apple.com/xcode/swiftui/)
[![License](https://img.shields.io/badge/License-MIT-2F855A?style=flat-square)](LICENSE)
[![本地运行](https://img.shields.io/badge/%E6%9C%AC%E5%9C%B0%E8%BF%90%E8%A1%8C-%E6%97%A0%E9%81%A5%E6%B5%8B-4A5568?style=flat-square)](#隐私)
[![中文 / English](https://img.shields.io/badge/%E4%B8%AD%E6%96%87%20%2F%20English-4A5568?style=flat-square)](README.md)
[![CI](https://github.com/NezhaCyber/NezhaCyberDevToolKit/actions/workflows/ci.yml/badge.svg)](https://github.com/NezhaCyber/NezhaCyberDevToolKit/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/NezhaCyber/NezhaCyberDevToolKit?style=flat-square&color=2F855A)](https://github.com/NezhaCyber/NezhaCyberDevToolKit/releases)
[![文档](https://img.shields.io/badge/%E6%96%87%E6%A1%A3-HTML%20%2B%20%E6%88%AA%E5%9B%BE-0A84FF?style=flat-square)](docs/index.html)
[![作者](https://img.shields.io/badge/%E4%BD%9C%E8%80%85-ctkqiang-0A84FF?style=flat-square&logo=github&logoColor=white)](https://github.com/ctkqiang)

<sub>[English](README.md) · 简体中文 · [文档站](docs/index.html)</sub>

</div>

---

## 概述

应用常驻 macOS 菜单栏，展示可安全释放的开发者缓存空间。每个全局缓存、构建产物和 APK 都是独立一行，提供准确路径、实际占用、最后修改时间、安全分级和独立的**清理**操作。

应用不提供“全部清理”。它覆盖开发者实际使用的工具链、AI/ML 模型缓存和少量需要管理员认证的共享系统缓存，遵循 macOS 的存储与交互规范，并为每一次删除保留审计记录。

应用只清理**磁盘缓存**，不会清理内存、日志、凭据、浏览器 Cookie、废纸篓或其他敏感应用数据。

## 功能

- **菜单栏汇总**：自绘 18 pt **N** 模板图标、等宽字体可回收总量、随扫描推进的确定性进度环、本地化提示与辅助功能标签；左键打开面板，右键菜单显示当前总量、项数与扫描时间。
- **逐项清理**：每个缓存或产物一行，显示安全缓存、需重新构建、谨慎操作三档分级。
- **原生交互**：AppKit 状态栏与 `NSPopover`、SwiftUI 内容、系统强调色、自动明暗模式、支持“减弱动态效果”、原生确认控件和数字动画。
- **实时系统看板**：面板顶部显示 CPU、内存、存储的已用量/总量、百分比、迷你历史曲线与精确数值提示。
- **硬件遥测**：独立窗口每两秒在本地采样 HID 温度传感器（CPU/PMU、GPU/PMU2、NAND、电池）、`AppleSMC` 风扇转速、IOReport 芯片功耗（CPU、GPU、ANE、DRAM，瓦特）、IOAccelerator 利用率、各核心负载、电池健康与整机信息。
- **系统活动**：独立窗口列出 CPU 与内存占用最高的进程，以及检测到的所有浏览器（Chrome、Firefox、Safari、Edge、Brave、Arc、Opera、Vivaldi、Chromium），包含运行状态、进程数、CPU 与内存。
- **可配置监控**：可选实时、5 分钟、15 分钟、30 分钟、50 分钟或 1 小时；仅当面板或系统活动窗口打开时采样。
- **可见进度**：扫描时显示已完成扫描器数量、总扫描器数量与发现项数；清理、APK 删除和管理员授权分别显示忙碌状态。
- **精确数值**：大小明确标注为磁盘实际分配字节、十进制单位；悬停可查看精确字节数、文件数量和修改时间；分组标题包含项数与分组总量。
- **浏览器/进程监控**：系统看板可打开“系统活动”窗口，查看 CPU 与内存最高的进程，以及各浏览器的进程数和资源占用。
- **Flutter APK 清理**：聚合工作区内 `build/` 目录下的 `.apk`，支持展开文件列表与一键清理。
- **更广的语言覆盖**：Python（pip、uv、Poetry、Conda）、Rust（Cargo、rustup）、Java（Maven、Ivy、JetBrains）、.NET（NuGet）、C/C++（ccache、sccache），以及 Flutter、Xcode、Android、Node.js、Go、Ruby 与 PHP。
- **AI/ML 缓存**：Hugging Face hub/datasets、PyTorch、Keras、Ollama、LM Studio、Whisper、MLX，以及 Cursor/Windsurf 缓存。模型凭据和访问令牌不在任何清理目标内。
- **AI 工具状态**：检测 Claude Code、OpenCode、Antigravity CLI、Qwen Code、Gemini CLI、Codex CLI、GitHub Copilot CLI、Aider、Cursor Agent、Doubao、WorkBuddy 与 DeepSeek Harness；AI 工具窗口显示安装/运行状态、当前进程内存与缓存总量，并可逐个缓存目录清理。技能、MCP 服务、插件、会话与配置永远不会成为清理目标。
- **管理员系统缓存**：内置固定共享缓存白名单；仅在 macOS 管理员认证后清理，且始终永久删除，不使用废纸篓。
- **进程感知**：清理前检测 Xcode、Android Studio、Gradle、Docker、Flutter 与 AI 运行时进程。
- **默认移入废纸篓**：只有主动选择后才执行永久删除。
- **审计日志**：成功、拒绝和失败操作都会写入本地轮转日志。
- **中英双语**：跟随系统语言，或在设置中手动切换。
- **本地优先**：无账号、无遥测、无网络请求、无第三方依赖。

## 菜单栏

<div align="center">
<img src="docs/assets/screenshots/status-item-zh.png" width="208" alt="NezhaCyberDevToolKit 状态栏图标">
<img src="docs/assets/screenshots/menu-bar-zh.png" width="100%" alt="macOS 菜单栏中的 NezhaCyberDevToolKit">
</div>

状态栏是应用一天中使用时间最长的界面，因此它被当作独立视图设计，而不是
“一个 SF Symbol 加一个数字”。

| 状态 | 图标 | 文本 | 提示 |
|------|------|------|------|
| 空闲 | 18 pt **N** 字形，2× 模板图 | 由 `show_size_in_menu_bar` 决定的可回收量，例如 `30.8 GB` | 汇总、精确分配字节、项数与上次扫描时间 |
| 扫描中 | 确定性进度环，随扫描器完成更新 | 上一次总量；首次扫描时显示 `…` | `正在扫描 6 / 15 个扫描器`、发现项数 |
| 无结果 | **N** 字形 | `0 B` | 未发现缓存项目 |
| 仅图标 | **N** 字形 | 隐藏 | 相同提示与辅助功能标签 |

右键菜单顶部重复当前总量与扫描时间，随后是重新扫描、系统活动、设置、打开完整
窗口与退出。字形、标题、提示和辅助功能文案均已本地化；模板图自动适配明暗菜单栏
和选中状态。

## AI 工具

<div align="center">
<img src="docs/assets/screenshots/agents-zh.png" width="560" alt="AI 工具窗口">
</div>

AI 工具窗口是 Mac 上 AI 编码工具的实时状态板：检测 Claude Code、OpenCode、
Antigravity CLI、Qwen Code、Gemini CLI、Codex CLI、GitHub Copilot CLI、Aider、
Cursor Agent、Doubao、WorkBuddy 与 DeepSeek Harness，显示安装/运行状态、匹配进程
与辅助进程的当前 RSS 内存，以及各缓存目录的实际占用。

- 每个缓存目录都有独立的**清理缓存**按钮与确认；面板中的 **AI 工具** 筛选也会列出
  相同的缓存条目。
- 窗口打开时每五秒刷新一次进程快照。
- 只登记明确的缓存目录。技能、MCP 服务定义、插件、会话、会话历史、附件与配置永远
  不会成为清理目标。
- 路径守卫还会拒绝包含 `skills`、`mcp`、`plugins` 或 `extensions` 的路径，并保护
  Claude projects、Gemini config 以及 DeepSeek Harness 的 profiles/sessions/attachments。

## 硬件

<div align="center">
<img src="docs/assets/screenshots/hardware-zh.png" width="860" alt="硬件窗口：温度、风扇、SoC 功耗、各核心负载、GPU、内存与电池">
</div>

**硬件** 可从面板顶部的温度计按钮、状态栏菜单或完整窗口中打开。它是一块技术读数
面板：所有数值都在进程内每两秒本地采样，不依赖特权守护进程，也不调用
`powermetrics`。

| 来源 | 指标 |
|------|------|
| `IOHIDEventSystemClient`（usage page `0xFF00`） | 全部 `PMU`/`PMU2` 核心温度、`NAND` 通道、电池气量表温度——MacBook Pro 上通常有 30 个以上传感器 |
| `IOReport` “Energy Model”（私有接口，通过 `dlopen` 加载） | CPU 封装、GPU、ANE、DRAM、DCS 功耗（瓦特）以及 SoC 合计；按每个通道的 `mJ`/`uJ`/`nJ` 单位换算到采样窗口 |
| `IOAccelerator` `PerformanceStatistics` | 设备/渲染器/光栅化利用率、GPU 已用与已分配内存 |
| `AppleSmartBattery` | 电量、相对设计容量的健康度、循环次数、电压、电流、功率、适配器、电芯温度 |
| `host_processor_info` + `sysctl` | 各核心负载（首次采样会预热计数基线）、平均负载、芯片与性能/能效核心数、内存、压缩内存、交换空间、内核与构建版本 |
| `system_profiler` | 机型名称、GPU 核心数、分辨率与刷新率 |

风扇转速是 macOS 目前唯一不再向非特权进程开放的一项：在 Apple 芯片上，`AppleSMC`
的用户客户端对键值读取返回 `kIOReturnNotPrivileged`（`0xe00002c7`），没有 root 就
读不到 `FNum`／`F0Ac`。因此 **读取风扇转速** 会请求 macOS 授权一次：应用通过
`osascript … with administrator privileges` 以 root 重新执行自身的
`--smc-fan-probe`，把风扇键值以 JSON 打印后立即退出。该辅助模式只读，绝不写入 SMC。

- 温度按传感器族分组，并按阈值着色；摘要卡片下方列出全部 HID 传感器原始读数。
- 功耗无需特权、完全本地：读的就是 `powermetrics` 使用的 Energy Model 计数器。
- 缺失的硬件会显示为「不可用」而不是报错：Intel Mac、虚拟机和无风扇机型只是少几行。
- 全部只读。窗口关闭后不再采样，也不会保存或上传任何数据。

## 支持的工具链

| 工具链 | 全局位置 | 工程内产物 |
|--------|----------|------------|
| **Flutter / Dart** | `~/.pub-cache`、Flutter SDK `bin/cache` | `build/`、`.dart_tool/`、APK 产物 |
| **Xcode / Swift** | DerivedData、Archives、iOS DeviceSupport、模拟器缓存、`com.apple.dt.Xcode`、CocoaPods 缓存与 spec 仓库、SwiftPM 缓存 | — |
| **Android / Gradle** | Gradle caches、wrapper dists、daemon logs、Android Studio 缓存与日志、Android build cache、SDK system images 与 NDK | Gradle 模块 `build/` |
| **Node.js** | npm、pnpm、Yarn、Bun 缓存，Playwright 与 Puppeteer 浏览器 | `node_modules/` |
| **Go** | `GOMODCACHE`、`GOCACHE` | — |
| **Python** | pip、uv、Poetry、Conda 包缓存 | — |
| **Rust** | Cargo registry/source/git 缓存、rustup 下载 | — |
| **Java / JVM** | Maven 本地仓库、Ivy 缓存、JetBrains 缓存 | — |
| **.NET** | NuGet 全局包与 HTTP 缓存 | — |
| **C / C++** | ccache、sccache | — |
| **AI / ML** | Hugging Face hub/datasets、PyTorch、Keras、Ollama 模型、LM Studio、Whisper、MLX、Cursor/Windsurf 缓存 | — |
| **AI 工具** | Claude Code、OpenCode、Antigravity CLI、Qwen、Gemini、Codex、Copilot、Aider、Cursor Agent、Doubao、WorkBuddy、DeepSeek Harness —— 状态、进程内存与缓存目录 | — |
| **System** | `/Library` 下固定共享缓存白名单（需要管理员认证） | — |
| **Docker** | `Docker.raw`、Colima/Lima/Rancher Desktop 虚拟机磁盘（仅展示）、build cache、悬空/未使用镜像、已停止容器；卷仅展示 | — |
| **Ruby** | gem home、Bundler 缓存、Homebrew 下载缓存 | `vendor/bundle/` |
| **PHP / Laravel** | Composer 缓存 | `vendor/`、`bootstrap/cache/` |

安全分级：

| 分级 | 含义 |
|------|------|
| **安全缓存** | 自动重建或可安全重新下载，不损失工程信息。 |
| **需重新构建** | 下次构建或安装时重建，可能消耗时间和带宽。 |
| **谨慎操作** | 归档、NDK/模拟器镜像、模型下载或发布产物，清理前请确认。 |

系统/共享缓存带有锁标识。点击清理后会明确提示 macOS 将要求管理员身份验证，并说明不使用废纸篓。取消授权不会删除任何内容。


### APK 清理

APK 卡片汇总工作区 `build/` 目录下所有 `*.apk`，显示 APK 数量、工程数量和总大小，可展开完整文件列表，并仅删除这些 APK。源码、锁文件、Gradle 配置和 iOS 工程不会被触碰。

## 界面

<div align="center">
<img src="docs/assets/screenshots/popover-zh.png" width="430" alt="面板，中文">
<img src="docs/assets/screenshots/system-activity-zh.png" width="560" alt="系统活动，中文">
</div>

<div align="center">
<img src="docs/assets/screenshots/settings-zh.png" width="430" alt="设置，中文">
<img src="docs/assets/screenshots/popover-en.png" width="430" alt="Popover, English">
</div>

以上截图来自实际运行的应用，而非设计稿。状态栏、面板、AI 工具、硬件、系统活动与设置
由 `scripts/screenshots.sh` 在 2× 分辨率下拍摄，并置于中性背景前；应用内置小型、
确定性的 `--screenshot session` 截图入口，UI 变更后可重新生成文档截图。英文版本
与中文文件并列存放在 `docs/assets/screenshots/`。

- 440 × 620 pt 面板，使用原生 `NSPopover` 呈现。
- 自绘 `N` 字形状态栏图标，旁边以等宽数字显示可回收总量。
- 设置、系统活动与概览窗口使用原生标题栏；面板保留系统玻璃效果并叠加轻微自适应着色，深浅桌面下都保持可读。
- 语义化文本颜色和 macOS 强调色；产品界面不出现自定义品牌主色。
- 数字变化、列表插入/移除、APK 列表展开和内联确认均带过渡动画。
- 设置窗口包含工作区、排除目录、删除方式、进程保护、语言与审计入口。
- 品牌和产品归属只出现在**关于**页面与本仓库的 Credits；日常使用中唯一的品牌元素是菜单栏图标。

## 架构

```mermaid
flowchart LR
    Status[NSStatusItem + NSPopover] --> UI[SwiftUI 界面]
    UI --> Model[AppModel · MainActor]
    Model --> Runner[ScanRunner · TaskGroup]
    Runner --> Providers[各工具链扫描器]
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
├── AppMain.swift                  @main 入口，配件模式
├── App/
│   ├── AppDelegate.swift          状态栏、窗口、激活策略
│   ├── AppModel.swift             状态、扫描、清理与设置绑定
│   ├── MenuBarController.swift    NSStatusItem、弹窗、右键菜单
│   ├── StatusBar.swift            菜单栏展示与模板图标
│   └── ScreenshotMode.swift       文档截图入口与背景窗口
├── Models/Models.swift            工具链、安全等级、目标与回执
├── Core/
│   ├── AppPaths.swift             配置与状态目录
│   ├── Config.swift               TOML 读写与 ConfigStore
│   ├── Localization.swift         中英文字符串表
│   ├── Formatters.swift           大小与相对时间格式化
│   └── CommandRunner.swift        受控子进程与进程监测
├── Scanner/
│   ├── BlockSizer.swift           按块统计的目录遍历
│   ├── ScanSupport.swift          扫描上下文、工具链路径、目标构建
│   ├── ProjectScanner.swift       工作区工程发现与 APK 查找
│   ├── AgentCatalog.swift         AI 工具检测、缓存与内存采样
│   └── Providers/                 Flutter、Android、Xcode、Node、Go、Docker、Ruby/PHP
├── Cleaner/
│   ├── PathGuard.swift            规范化白名单、黑名单、符号链接与 .git 规则
│   ├── CleanEngine.swift          废纸篓/永久删除、Docker prune、APK 清理
│   └── AuditLog.swift             可轮转的 TSV 审计日志
└── UI/                            面板、AI 工具、APK 卡片、列表行、设置、主题

scripts/
├── build-app.sh                   生成 release .app 与 ad-hoc 签名
├── package-release.sh             生成本地 DMG + PKG + 校验与安装说明
├── generate-icons.sh              SVG 品牌母版 -> PNG 与 AppIcon.icns
├── generate_xcodeproj.rb          重新生成 Xcode 工程
├── screenshots.sh                 生成中英双语文档截图
└── watch-actions.sh               轮询最近的 GitHub Actions 运行

docs/
├── index.html                     中英双语文档站
├── ARCHITECTURE.md                运行时与删除不变量
└── assets/                        品牌母版、截图与样式
```

Xcode 工程、App 产品、仓库与 Swift package 统一使用名称 `NezhaCyberDevToolKit`。

大小统计、并发和删除不变量详见 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)，安全策略见 [SECURITY.md](SECURITY.md)。

### 物理占用

`BlockSizer` 使用 `lstat(2)` 遍历并按 `st_blocks * 512` 累加。稀疏文件和 Docker 镜像按实际分配统计，硬链接按 `(st_dev, st_ino)` 去重，符号链接跳过，跨设备条目忽略。目录遍历设有上限，避免异常扫描。

各扫描器并发执行，完成一个即向界面发布一个结果。

## 测试

```bash
swift build --build-tests
swift test
```

测试覆盖实际占用统计、符号链接与硬链接、路径守卫（含管理员白名单）、TOML 配置、清理回执与审计轮转、APK 发现、AI/语言缓存发现、Docker 大小解析、管理员授权取消以及带超时的子进程执行。`StatusBarTests` 覆盖菜单栏各状态、本地化、辅助功能文案、进度边界与截图请求解析；`AgentTests` 覆盖 AI 工具目录、缓存候选、技能/MCP 保护与状态合并。`.github/workflows/ci.yml` 会在 macOS runner 上执行 SwiftPM 构建、测试和未签名的 Xcode Debug 构建。

界面行为通过真实扫描人工验证，并可用截图脚本复核；当前没有自动化 UI 测试。悬浮面板依赖窗口服务器、系统材质和辅助功能设置。

## 安全模型


1. **规范化路径**：先 `lstat` 校验，再解析符号链接并标准化。
2. **白名单**：目标必须位于已知全局缓存根目录（包含 AI、语言与编辑器缓存），或位于工作区内且包含受认可的产物目录名（`node_modules`、`build`、`DerivedData`、`.dart_tool`、`.gradle`、`vendor`、`.pub-cache`、`Pods`、`bootstrap/cache`）。APK 必须以 `.apk` 结尾且位于 `build/` 下。
3. **黑名单**：拒绝 `/`、`/System`、`/Applications`、`/Library`、`/usr`、`/bin`、`/sbin`、`/etc`、`/var`、`/private`、`/opt`、`/Users`、用户主目录，以及 `Desktop`、`Documents`、`Downloads`、`.ssh`、`.gnupg`、`.aws`、`~/Library/Keychains`、`~/Library/Messages`、`~/Library/Mail`、`~/Library/Safari`、`~/Library/Mobile Documents`。目标不能是工作区根目录或其祖先。
4. **符号链接保护**：目标是符号链接时拒绝；统计与删除过程中跳过符号链接。
5. **Git 保护**：路径包含名为 `.git` 的组件时拒绝；直接包含 `.git` 的目录视为仓库根并拒绝。
6. **进程感知**：开发工具运行时会提示；开启严格保护后直接拒绝。
7. **废纸篓优先**：永久删除需主动开启，确认条始终显示字节数与删除方式。
8. **管理员路径**：共享系统缓存使用独立的固定白名单，通过 `/usr/bin/osascript` 获取 macOS 原生管理员授权。Shell 命令固定，规范化路径通过 AppleScript `quoted form` 传入，并拒绝控制字符；该操作始终永久删除。
9. **审计**：成功、拒绝和失败写入 `~/.local/share/nezha-dev-toolkit/cleanup.log`，超过 1 MiB 自动轮转。

Docker 操作仅限 `docker builder prune -f`、`docker image prune -f`、`docker image prune -a -f`（未使用镜像）与 `docker container prune -f`（已停止容器）。卷、运行中的容器和正在使用的镜像不会被触碰；卷、虚拟机磁盘与 `Docker.raw` 仅展示。NezhaCyberDevToolKit 也会识别 Colima、Lima 与 Rancher Desktop 虚拟机磁盘，即使当前 context 不是 Docker Desktop 也能看到运行时占用。Docker 服务不可用时，面板会显示守护进程状态。

> NezhaCyberDevToolKit 有意**不启用沙盒**：读取 `~/Library`、`~/.gradle`、SDK 与任意工作区需要广泛文件权限。本地构建使用 ad-hoc 签名。若要上架 Mac App Store，需要改用安全作用域书签和不同的存储层。

## 安装发行版

发行页提供 ad-hoc 签名、同时支持 Apple silicon 与 Intel 的通用 macOS 应用，
包含拖拽安装 **DMG**、**PKG** 安装包、`SHA256SUMS.txt` 与中英 `INSTALL.md`。
从 [GitHub Releases](https://github.com/NezhaCyber/NezhaCyberDevToolKit/releases)
下载最新发行版：

```bash
cd ~/Downloads
shasum -a 256 --check SHA256SUMS.txt
open NezhaCyberDevToolKit-1.1.0.dmg
# 或：open NezhaCyberDevToolKit-1.1.0.pkg
```

DMG 安装：把应用拖入应用程序，首次启动右键 → **打开**。PKG：右键
`NezhaCyberDevToolKit-1.1.0.pkg` → **打开**；用户确认安装后，postinstall 会清除
隔离属性。

应用没有 Dock 图标，请在菜单栏寻找 **N** 图标与可回收总量。由于发行版使用
ad-hoc 签名（没有 Apple Developer ID），从网络下载的包需要移除隔离属性。

### 本地 DMG / PKG（无需 Apple 账号）

需要把应用交给没有 Apple Developer 账号的用户时，可生成本地发行目录，包含
拖拽安装 DMG、PKG 安装包、校验文件与中英安装说明：

```bash
./scripts/package-release.sh
```

产物位于 `dist/release/`：

```
NezhaCyberDevToolKit-1.1.0.dmg
NezhaCyberDevToolKit-1.1.0.pkg
SHA256SUMS.txt
INSTALL.md
```

应用为通用二进制并使用 ad-hoc 签名；DMG 与 PKG 没有 Developer ID 签名或公证。
下载后首次启动时 macOS 会要求确认：右键点击应用 → **打开**，或执行
`xattr -dr com.apple.quarantine /Applications/NezhaCyberDevToolKit.app`。
PKG 的 postinstall 会在用户确认安装后移除隔离属性。本地直接构建的
`dist/NezhaCyberDevToolKit.app` 没有隔离属性，可直接打开。

## 构建与运行

### 环境

| 项目 | 版本 |
|------|------|
| macOS | 13 Ventura 及以上 |
| Xcode | 建议 15+（Swift 5.9+），命令行工具也可通过 SwiftPM 构建 |
| Apple 开发者账号 | 本地运行不需要 |
| 第三方依赖 | 无 |

已在 macOS 26.7 + Xcode 27.2 验证；部署目标 macOS 13.0。

### Xcode

```bash
git clone git@github.com:NezhaCyber/NezhaCyberDevToolKit.git
cd NezhaCyberDevToolKit
open NezhaCyberDevToolKit.xcodeproj
```

1. 选择 **NezhaCyberDevToolKit** target → **Signing & Capabilities**。
2. **Team** 留空，签名证书选择 **Sign to Run Locally**（工程使用 `CODE_SIGN_IDENTITY = "-"`）。
3. 按 **⌘R**。NezhaCyberDevToolKit 不显示 Dock 图标，会出现在菜单栏。

新增或移动 Swift 文件后可重新生成工程：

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

生成签名的 `.app`：

```bash
./scripts/build-app.sh
open dist/NezhaCyberDevToolKit.app
```

可用 `CONFIG`、`VERSION`、`BUILD_NUMBER` 覆盖默认值。

### 没有付费 Apple 开发者账号

本地构建使用 ad-hoc 签名，不需要团队、描述文件或公证。Gatekeeper 只会拦截从网络下载的包。把 `dist/NezhaCyberDevToolKit.app` 移到其他 Mac 时，可右键 → **打开**，或执行：

```bash
xattr -dr com.apple.quarantine /Applications/NezhaCyberDevToolKit.app
```

### 权限

- 扫描 `~/Desktop` 会触发系统的文件夹访问提示。
- 部分受保护目录需要**完全磁盘访问权限**，无法读取的目录会跳过。
- 不申请、不使用网络权限。

## 配置

首次修改设置后生成 `~/.config/nezha-dev-toolkit/config.toml`：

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

工作区与排除目录在扫描时展开并去重；排除项按路径前缀、不区分大小写匹配。

## 审计日志

`~/.local/share/nezha-dev-toolkit/cleanup.log`，制表符分隔：

```
2026-12-04T23:40:12+08:00	permanent	target	ok	4821389824	/Users/you/Library/Developer/Xcode/DerivedData/MyApp-abc	DerivedData · MyApp
2026-12-04T23:41:03+08:00	trash	apk	ok	14913712	/Users/you/Projects/shop/build/app/outputs/flutter-apk/app-release.apk	project=shop
```

列依次为：时间 · 方式 · 动作（`target`、`apk`、`docker`）· 结果 · 字节 · 路径 · 备注。超过 1 MiB 轮转为 `cleanup.log.1`。

## 隐私

- 无网络请求、无遥测、无账号。
- 仅调用本地子进程：`go env`、`brew --cache`、`docker info`、`docker system df`、`docker * prune`、用于进程提示的 `ps`，以及仅在用户授权共享系统缓存删除时调用的 `osascript`。
- 配置和审计数据均保存在用户主目录。
- 无第三方 Swift 依赖。

## 已知限制

- Xcode 内部 DerivedData 缓存（`ModuleCache.noindex`、`SDKStatCaches.noindex` 等）会从工程列表中过滤；自定义 `-derivedDataPath` 不会被扫描。
- APK 发现仅遍历工作区下名为 `build/` 的目录。
- 进程检测基于 `ps` 命令行，属于启发式判断。
- Docker 支持需要本地 daemon 与 CLI。卷不会被清理；未使用镜像清理后可能需要重新拉取。虚拟机磁盘仅展示，删除会破坏容器运行时状态。
- 共享系统缓存是固定白名单，不提供整目录 `/Library/Caches` 清理。
- AI 模型缓存可能很大，清理后需重新下载模型或数据集。
- 内存、日志、凭据、浏览器 Cookie 与废纸篓不在清理范围内；系统看板只读取内存与存储遥测。
- 浏览器检测依赖已知应用名与进程树；重命名二进制或非标准安装包可能无法正确归属。
- CPU/内存采样使用公开 host 统计与 `ps`；不采集 GPU 与能耗指标。
- 应用没有定时任务或后台监听。
- 未启用沙盒；上架 Mac App Store 需要安全作用域书签。
- 路径校验与实际删除不是原子操作，并发本地进程存在竞态，详见 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)。

## 持续集成与发布

两个 workflow 让仓库的 Actions 用量保持克制，也让产物来源清晰。

**`ci.yml`** 在推送到 `main` 与 Pull Request 时运行，使用 concurrency 取消
过期运行，并通过 `paths-ignore` 跳过纯文档变更。它在同一个 macOS runner、同一
个 job 中执行 SwiftPM 构建与测试以及未签名的 Xcode Debug 构建。

**`release.yml`** 是唯一会发布的 workflow：仅在 `v*` tag（或手动触发）运行，
先校验 tag 与 `MARKETING_VERSION` 一致，再用 `scripts/package-release.sh` 构建
通用应用、带品牌布局的拖拽 DMG 与 PKG 安装包。workflow 会挂载并校验 DMG、
校验 PKG 载荷与 postinstall、检查 `arm64`/`x86_64` 架构与 SHA-256，最后通过内置
`GITHUB_TOKEN` 调用 `gh release create`，发布 DMG、PKG、`SHA256SUMS.txt` 与
`INSTALL.md`。整个过程不使用第三方发布 action，普通推送也不会触发发布任务。

`scripts/watch-actions.sh --once` 会打印最近运行并在失败时返回非零；去掉
`--once` 可循环轮询。它需要已认证的 `gh`（`gh auth login`），是在终端里盯发布
状态、无需一直开着 Actions 页面的最快方式。

```bash
git tag -a v1.1.0 -m "NezhaCyberDevToolKit 1.1.0"
git push origin v1.1.0
```

发布 job 具有幂等性：tag 已存在 Release 时直接跳过，避免重复构建、重复上传
资产或浪费 Actions 分钟数。

## 状态

当前实现覆盖菜单栏应用、自绘状态栏展示（字标、确定性扫描进度环、本地化提示与
右键汇总）、十六个扫描器（十五类工具链 + AI 工具状态与缓存）、APK 清理、受控删除、
废纸篓/永久删除、审计轮转、进程提示、中英双语、自动外观、过渡动画与“减弱动态
效果”支持。AI 工具窗口会报告已安装/运行中的 AI 编码工具、进程内存与缓存目录，同时
保护技能、MCP 服务、插件、会话与配置。测试套件包含 55 个 XCTest 用例，Xcode 工程
无第三方依赖。
文档截图由应用自身生成，存放在 `docs/assets/screenshots`。

## 致谢

由 **哪吒网络安全 (NezhaCyber)** 开发 — [@ctkqiang](https://github.com/ctkqiang)。
产品品牌仅出现在“关于”页面、上文所述的菜单栏图标以及本致谢中。

`docs/assets/brand/` 中的品牌资产以矢量母版为准：`app-icon.svg`、`mark.svg`、
`wordmark-light.svg`、`wordmark-dark.svg`、`social-preview.svg` 与
`dmg-background.svg`。
`scripts/generate-icons.sh` 使用 `rsvg-convert` 与 `iconutil` 从母版生成各尺寸
PNG 与 `Resources/AppIcon.icns`；生成结果已提交，构建时无需额外工具。

## 许可证

[MIT](LICENSE) © 2027 哪吒网络安全 (NezhaCyber)。

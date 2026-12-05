import Foundation

enum AppLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case system
    case english
    case chinese

    var id: String { rawValue }

    var labelKey: TextKey {
        switch self {
        case .system: return .langSystem
        case .english: return .langEnglish
        case .chinese: return .langChinese
        }
    }

    func resolve(preferredLanguages: [String] = Locale.preferredLanguages) -> ResolvedLanguage {
        switch self {
        case .english: return .en
        case .chinese: return .zh
        case .system:
            let first = preferredLanguages.first?.lowercased() ?? "en"
            return first.hasPrefix("zh") ? .zh : .en
        }
    }
}

enum ResolvedLanguage: String, Sendable {
    case en
    case zh

    var locale: Locale {
        Locale(identifier: self == .zh ? "zh_Hans_CN" : "en_US")
    }
}

enum TextKey: String, CaseIterable, Sendable {
    case appName, tagline, madeBy
    case totalReclaimable, itemCount, apkCount
    case totalDetail, allocationNote, scanProgressDetail
    case sectionSummary, sectionDetail, targetSizeDetail, dockerSizeDetail, apkDetail
    case itemsLabel, apksLabel
    case rescan, scanning, settings, pin, unpin, expand, quit
    case searchPlaceholder, clear
    case filterAll, filterMobile, filterXcode, filterAndroid, filterLanguages, filterAI, filterAgents, filterInfrastructure
    case safeCache, rebuildRequired, caution
    case apkTitle, apkSubtitle, viewList, hideList, sweepAll, sweepConfirmTitle, sweepConfirmBody
    case cancel, confirmSweep, apkSwept, apkSweepPartial, fileCount, lastModified
    case clean, cleaning, authorizing, deleteApks, confirmCleanTitle, cleanNow
    case sweepingApks, freedExact, trashedExact
    case requiresAdmin, adminCleanBody, authorizeClean, authorizationCancelled
    case freed, trashed, cleanFailed
    case processWarning, processBlocked
    case runXcode, runAndroidStudio, runGradle, runDocker, runFlutter, runAI
    case noTargetsTitle, noTargetsBody, noMatchesTitle, noMatchesBody
    case scanAge, scannedJustNow, neverScanned
    case settingsTitle, workspaceRoots, workspaceRootsHint, addFolder, remove
    case exclusions, exclusionsHint, addExclusion
    case deletionMode, trashMode, permanentMode, trashHint, permanentHint
    case autoCleanSafe, autoCleanSafeHint, strictGuard, strictGuardHint
    case language, langSystem, langEnglish, langChinese, appearanceHint
    case rescanOnOpen, rescanOnOpenHint, showSizeInMenuBar
    case statusBarSummary, statusBarTooltip, statusBarScanningTooltip, statusBarAccessibility
    case statusBarMenuHeader, statusBarMenuDetail, statusBarScanDetail, statusBarEmpty
    case auditLog, auditLogHint, openLog, openConfigFolder, resetDefaults
    case localOnlyShort, auditShort, noWorkspaceRoots, noExclusions
    case about, version, localOnly, safetyNote, protectedNote
    case dockerDown, dockerDaemonDown, inspectOnly, dockerPruned
    case dockerBuildCache, dockerDanglingImages, dockerStoppedContainers, dockerDiskImage
    case scanNow, done
    case copied, revealInFinder, copyPath
    case overview, closingHint
    case systemTitle, systemActivity, systemDetails, openActivity
    case cpu, memory, storage, cpuCores, usedOfTotal, collectingMetrics
    case topCPU, topMemory, browsers, noBrowsers, notRunning, processCount
    case topConsumer, noActivity, updatedAt, activityHint
    case monitorInterval, monitorIntervalHint, intervalRealtime, interval5m, interval15m, interval30m, interval50m, interval1h
    case aiTools, aiToolsHint, agentRunning, agentInstalled, agentCachesOnly, agentNotInstalled
    case agentMemory, agentCache, agentProcesses, agentNoCaches, agentCleanCaches, agentRefresh
    case agentDetectedCount, agentNotDetected, agentSkillsSafe, agentRunningWarning, agentNoExecutable
    case agentCacheNote, agentIdle, agentDetected, agentCacheCount
    case hardware, hardwareHint, hardwareSampling, hardwareUnavailable, hardwareRefresh
    case thermalAndFans, fans, fanUnavailable, cpuDieMax, gpuDieMax, ssdTemperature, batteryTemperature
    case temperatureSensors, smcFanSensors, noTemperatureSensors
    case batteryHealth, cycleCount, designCapacity, maxCapacity, voltage, amperage, power, adapter, condition, powerSource
    case gpuDisplay, utilization, rendererUtilization, tilerUtilization, gpuMemory
    case perCoreLoad, loadAverage, uptimeLabel, compressedMemory, swapMemory
    case hardwareModel, hardwareChip, hardwareCores, hardwarePerformance, hardwareEfficiency, hardwareOS
    case hardwareBuild, hardwareKernel, hardwareArchitecture, hardwareDisplay
    case lowPowerModeOn, lowPowerModeOff, thermalNominal, thermalFair, thermalSerious, thermalCritical, thermalUnknown, hardwareTimeRemaining
    case hardwareSensorSummary, socPower, powerCpu, powerGpu, powerAne, powerDram, powerTotal
    case fanNeedsAdmin, fanUnlock, fanAdminSample, fanProbeFailed, fanProbeUnsupported
    case usedLabel, freeLabel, swapTotalLabel, diskTotalLabel, allocatedLabel, physicalCoresFormat
    case hardwareHidSensors, acPower, onBattery, chargingLabel, gpuCoresLabel, batteryGood, batteryService
    case powerWindow
}

enum L10n {
    static func text(_ key: TextKey, _ language: ResolvedLanguage) -> String {
        guard let entry = table[key] else { return key.rawValue }
        return language == .zh ? entry.zh : entry.en
    }

    private static let table: [TextKey: (en: String, zh: String)] = [
        .appName: ("NezhaCyberDevToolKit", "NezhaCyberDevToolKit"),
        .tagline: ("Developer cache manager for macOS.", "macOS 开发者缓存管理器。"),
        .madeBy: ("Made by NezhaCyber", "由 NezhaCyber 打造"),
        .totalReclaimable: ("Reclaimable", "可回收（实际占用）"),
        .totalDetail: ("%d cleanable items · %@ allocated on disk. Decimal units. Trash mode releases space only after the Trash is emptied.", "%d 个可清理项 · 实际占用 %@。采用十进制单位。废纸篓模式需清空废纸篓后才会释放空间。"),
        .allocationNote: ("Sizes are allocated disk bytes, decimal units.", "大小按磁盘实际分配字节统计，采用十进制单位。"),
        .scanProgressDetail: ("Scanned %d of %d providers · %d items found", "已扫描 %d / %d 个扫描器 · 发现 %d 项"),
        .sectionSummary: ("%d items · %@", "%d 项 · %@"),
        .sectionDetail: ("%d items · %@ allocated on disk", "%d 项 · 实际占用 %@"),
        .targetSizeDetail: ("%d files · %@ allocated on disk (decimal) · modified %@", "%d 个文件 · 实际占用 %@（十进制）· 修改于 %@"),
        .dockerSizeDetail: ("Reclaimable reported by docker system df: %@", "docker system df 报告的可回收量：%@"),
        .apkDetail: ("%d APKs · %@ allocated across %d projects", "%d 个 APK · 实际占用 %@ · 覆盖 %d 个工程"),
        .itemCount: ("%d items", "%d 项"),
        .apkCount: ("%d APKs", "%d 个 APK"),
        .itemsLabel: ("items", "项"),
        .apksLabel: ("APKs", "个 APK"),

        .rescan: ("Rescan", "重新扫描"),
        .scanning: ("Scanning", "扫描中"),
        .settings: ("Settings", "设置"),
        .pin: ("Pin popover", "固定面板"),
        .unpin: ("Unpin popover", "取消固定"),
        .expand: ("Open full window", "打开完整窗口"),
        .quit: ("Quit", "退出"),

        .searchPlaceholder: ("Filter by project or path", "按工程名或路径筛选"),
        .clear: ("Clear", "清空"),
        .filterAll: ("All", "全部"),
        .filterMobile: ("Flutter", "Flutter"),
        .filterXcode: ("Xcode", "Xcode"),
        .filterAndroid: ("Android", "Android"),
        .filterLanguages: ("Languages", "语言工具链"),
        .filterAI: ("AI / ML", "AI / ML"),
        .filterAgents: ("AI Tools", "AI 工具"),
        .filterInfrastructure: ("Infra", "基础设施"),

        .safeCache: ("Safe Cache", "安全缓存"),
        .rebuildRequired: ("Rebuild Required", "需重新构建"),
        .caution: ("Caution", "谨慎操作"),

        .apkTitle: ("Found %d Flutter APKs across %d projects", "发现 %d 个 Flutter APK，覆盖 %d 个工程"),
        .apkSubtitle: ("%@ allocated total · only .apk files are removed", "实际占用共 %@ · 仅删除 .apk 文件"),
        .viewList: ("View List", "查看列表"),
        .hideList: ("Hide List", "收起列表"),
        .sweepAll: ("Sweep All APKs", "一键清理 APK"),
        .sweepConfirmTitle: ("Sweep %d APKs?", "确认清理 %d 个 APK？"),
        .sweepConfirmBody: ("Only .apk files inside build folders are removed.", "仅删除 build 目录中的 .apk 文件。"),
        .cancel: ("Cancel", "取消"),
        .confirmSweep: ("Sweep", "确认清理"),
        .apkSwept: ("Swept %d APKs · %@ allocated", "已清理 %d 个 APK · 实际占用 %@"),
        .apkSweepPartial: ("%d removed · %d failed", "已删除 %d 个 · 失败 %d 个"),
        .fileCount: ("%d files", "%d 个文件"),
        .lastModified: ("Modified %@", "修改于 %@"),

        .clean: ("Clean", "清理"),
        .cleaning: ("Cleaning", "清理中"),
        .authorizing: ("Authorizing", "授权中"),
        .sweepingApks: ("Removing APKs", "正在删除 APK"),
        .freedExact: ("Freed %@ (%@ allocated)", "已释放 %@（实际占用 %@）"),
        .trashedExact: ("Moved %@ to Trash (not reclaimed; %@ allocated)", "已将 %@ 移至废纸篓（尚未释放；实际占用 %@）"),
        .deleteApks: ("Delete APKs", "删除 APK"),
        .confirmCleanTitle: ("Clean %@?", "确认清理 %@？"),
        .cleanNow: ("Clean Now", "立即清理"),
        .freed: ("Freed %@", "已释放 %@"),
        .trashed: ("Moved %@ to Trash", "已将 %@ 移至废纸篓"),
        .cleanFailed: ("Cleanup failed: %@", "清理失败：%@"),
        .requiresAdmin: ("Administrator authorization required", "需要管理员授权"),
        .adminCleanBody: ("macOS will request administrator authentication. This permanently deletes the cache; Trash does not apply.", "macOS 将要求管理员身份验证。缓存会被永久删除，不使用废纸篓。"),
        .authorizeClean: ("Authorize & Clean", "授权并清理"),
        .authorizationCancelled: ("Administrator authorization was cancelled.", "已取消管理员授权。"),
        .processWarning: ("%@ is running", "%@ 正在运行"),
        .processBlocked: ("Blocked: %@ is running", "已阻止：%@ 正在运行"),
        .runXcode: ("Xcode", "Xcode"),
        .runAndroidStudio: ("Android Studio", "Android Studio"),
        .runGradle: ("Gradle daemon", "Gradle 守护进程"),
        .runDocker: ("Docker Desktop", "Docker Desktop"),
        .runFlutter: ("Flutter build", "Flutter 构建进程"),
        .runAI: ("AI tool", "AI 工具"),

        .noTargetsTitle: ("Nothing to clean yet", "暂无可清理项"),
        .noTargetsBody: ("Covers mobile, Apple, language, AI/ML and infrastructure caches.", "覆盖移动端、Apple、语言工具链、AI/ML 与基础设施缓存。"),
        .noMatchesTitle: ("No matches", "没有匹配项"),
        .noMatchesBody: ("Adjust the filter or the search text.", "请调整筛选条件或搜索词。"),
        .scanAge: ("Scanned %@", "扫描于 %@"),
        .scannedJustNow: ("Scanned just now", "刚刚扫描"),
        .neverScanned: ("Not scanned yet", "尚未扫描"),

        .settingsTitle: ("Settings", "设置"),
        .workspaceRoots: ("Workspace roots", "工作区目录"),
        .workspaceRootsHint: ("Project artifacts and APK sweeps stay inside these folders.", "工程产物与 APK 清理仅限这些目录。"),
        .addFolder: ("Add Folder", "添加目录"),
        .remove: ("Remove", "移除"),
        .exclusions: ("Exclusions", "排除目录"),
        .exclusionsHint: ("Skipped while walking workspace roots.", "遍历工作区时跳过。"),
        .addExclusion: ("Add Exclusion", "添加排除目录"),
        .deletionMode: ("Deletion mode", "删除方式"),
        .trashMode: ("macOS Trash", "移至废纸篓"),
        .permanentMode: ("Permanent", "永久删除"),
        .trashHint: ("Space returns after the Trash is emptied.", "清空废纸篓后才会真正释放空间。"),
        .permanentHint: ("Immediate and cannot be undone.", "立即生效，无法恢复。"),
        .autoCleanSafe: ("Clean Safe Cache without confirmation", "安全缓存免确认"),
        .autoCleanSafeHint: ("Applies only to rows tagged Safe Cache.", "仅对标记为安全缓存的条目生效。"),
        .strictGuard: ("Block cleanup while developer tools run", "工具运行时阻止清理"),
        .strictGuardHint: ("Xcode, Android Studio, Gradle, Docker, Flutter builds.", "Xcode、Android Studio、Gradle、Docker 与 Flutter 构建。"),
        .language: ("Language", "语言"),
        .langSystem: ("Follow System", "跟随系统"),
        .langEnglish: ("English", "English"),
        .langChinese: ("简体中文", "简体中文"),
        .appearanceHint: ("Appearance follows macOS automatically.", "外观自动跟随 macOS。"),
        .rescanOnOpen: ("Rescan when the popover opens", "打开面板时重新扫描"),
        .rescanOnOpenHint: ("Refreshes stale data after five minutes.", "数据超过五分钟时自动刷新。"),
        .showSizeInMenuBar: ("Show reclaimable size in the menu bar", "在菜单栏显示可回收大小"),
        .statusBarSummary: ("%@ reclaimable · %d items · %@ on disk", "%@ 可回收 · %d 项 · 实际占用 %@"),
        .statusBarTooltip: ("Cache manager — %@.\nUpdated %@. Click for details.", "缓存管理器 — %@。\n更新于 %@。点击查看详情。"),
        .statusBarScanningTooltip: ("Scanning %d of %d providers…\n%d items found so far.", "正在扫描 %d / %d 个扫描器…\n已发现 %d 项。"),
        .statusBarAccessibility: ("Cache manager, %@ reclaimable across %d items. %@.", "缓存管理器，可回收 %@，共 %d 项。%@。"),
        .statusBarMenuHeader: ("%@ reclaimable", "可回收 %@"),
        .statusBarMenuDetail: ("%d items · updated %@", "%d 项 · 更新于 %@"),
        .statusBarScanDetail: ("Scanning %d of %d providers", "正在扫描 %d / %d 个扫描器"),
        .statusBarEmpty: ("Cache manager — no cache targets found.", "缓存管理器 — 未发现缓存项目。"),
        .auditLog: ("Audit log", "审计日志"),
        .auditLogHint: ("Every cleanup appends time, size and mode to cleanup.log.", "每次清理都会将时间、大小与方式写入 cleanup.log。"),
        .openLog: ("Open Log", "打开日志"),
        .openConfigFolder: ("Open Config Folder", "打开配置目录"),
        .resetDefaults: ("Reset to Defaults", "恢复默认"),
        .about: ("About", "关于"),
        .version: ("Version", "版本"),
        .localOnly: ("Local only. No network, no telemetry, no accounts.", "完全本地运行，无网络请求、无遥测、无账号。"),
        .localOnlyShort: ("Local only · no telemetry", "本地运行 · 无遥测"),
        .auditShort: ("Audit", "审计"),
        .noWorkspaceRoots: ("No workspace folders yet", "尚未添加工作区"),
        .noExclusions: ("No excluded folders", "尚未添加排除目录"),
        .safetyNote: ("Canonical paths are checked against an allowlist before anything is removed.", "删除前会对规范化路径进行白名单校验。"),
        .protectedNote: ("Always protected: home folders, /System, /Applications, .git, .ssh, .aws.", "始终保护：主目录、/System、/Applications、.git、.ssh、.aws。"),

        .dockerDown: ("Docker daemon offline", "Docker 服务未连接"),
        .dockerDaemonDown: ("Start Docker Desktop to inspect build cache and dangling images.", "启动 Docker Desktop 后可查看构建缓存与悬空镜像。"),
        .inspectOnly: ("Inspect only", "仅查看"),
        .dockerPruned: ("Docker prune finished", "Docker 清理完成"),
        .dockerBuildCache: ("Build cache", "构建缓存"),
        .dockerDanglingImages: ("Dangling images", "悬空镜像"),
        .dockerStoppedContainers: ("Stopped containers", "已停止容器"),
        .dockerDiskImage: ("Docker.raw disk image", "Docker.raw 磁盘镜像"),

        .scanNow: ("Scan Now", "立即扫描"),
        .done: ("Done", "完成"),
        .copied: ("Path copied", "路径已复制"),
        .revealInFinder: ("Reveal in Finder", "在 Finder 中显示"),
        .copyPath: ("Copy Path", "复制路径"),
        .overview: ("Overview", "概览"),
        .closingHint: ("Click the menu bar icon to reopen.", "点击菜单栏图标可重新打开。"),

        .systemTitle: ("System", "系统"),
        .systemActivity: ("System Activity", "系统活动"),
        .systemDetails: ("Details", "详情"),
        .openActivity: ("Open System Activity", "打开系统活动"),
        .cpu: ("CPU", "CPU"),
        .memory: ("Memory", "内存"),
        .storage: ("Storage", "存储"),
        .cpuCores: ("%d cores", "%d 核"),
        .usedOfTotal: ("%@ of %@", "%@ / %@"),
        .collectingMetrics: ("Collecting system metrics…", "正在收集系统指标…"),
        .topCPU: ("Top CPU", "CPU 占用最高"),
        .topMemory: ("Top Memory", "内存占用最高"),
        .browsers: ("Browsers", "浏览器"),
        .noBrowsers: ("No supported browsers running", "未检测到运行中的浏览器"),
        .notRunning: ("Not running", "未运行"),
        .processCount: ("%d processes", "%d 个进程"),
        .topConsumer: ("Top: %@ · %@ CPU · %@", "最高：%@ · %@ CPU · %@"),
        .noActivity: ("No active processes", "暂无活跃进程"),
        .updatedAt: ("Updated %@", "更新于 %@"),
        .activityHint: ("Process and browser figures are sampled locally; no data leaves this Mac.", "进程与浏览器数据均在本地采样，不会离开本机。"),
        .monitorInterval: ("System refresh interval", "系统刷新间隔"),
        .monitorIntervalHint: ("Monitoring runs while the popover or System Activity window is open.", "仅在面板或系统活动窗口打开时采样。"),
        .intervalRealtime: ("Real time", "实时"),
        .interval5m: ("5 minutes", "5 分钟"),
        .interval15m: ("15 minutes", "15 分钟"),
        .interval30m: ("30 minutes", "30 分钟"),
        .interval50m: ("50 minutes", "50 分钟"),
        .interval1h: ("1 hour", "1 小时"),

        .aiTools: ("AI Tools", "AI 工具"),
        .aiToolsHint: ("Memory and cache status for installed AI coding tools. Skills, MCP servers, plugins and sessions are never touched.", "已安装 AI 编码工具的内存与缓存状态；不会删除技能、MCP、插件或会话。"),
        .agentRunning: ("Running", "运行中"),
        .agentInstalled: ("Installed", "已安装"),
        .agentCachesOnly: ("Caches only", "仅发现缓存"),
        .agentNotInstalled: ("Not installed", "未安装"),
        .agentMemory: ("Memory", "内存"),
        .agentCache: ("Cache", "缓存"),
        .agentProcesses: ("%d processes", "%d 个进程"),
        .agentNoCaches: ("No cleanable cache", "暂无可清理缓存"),
        .agentCleanCaches: ("Clean cache", "清理缓存"),
        .agentRefresh: ("Refresh", "刷新"),
        .agentDetectedCount: ("%d detected · %d running", "检测到 %d 个 · 运行中 %d 个"),
        .agentNotDetected: ("Not detected", "未检测到"),
        .agentSkillsSafe: ("Skills · MCP · plugins · sessions protected", "技能 · MCP · 插件 · 会话受保护"),
        .agentRunningWarning: ("Running — quit it before cleaning for best results.", "正在运行——建议退出后再清理。"),
        .agentNoExecutable: ("Caches found, but no CLI or app was detected.", "发现缓存，但未检测到命令行或应用。"),
        .agentCacheNote: ("Only cache folders are listed. Skills, MCP servers, plugins and sessions are excluded.", "仅列出缓存目录；技能、MCP、插件与会话不在清理范围内。"),
        .agentIdle: ("Not running", "未运行"),
        .agentDetected: ("Detected", "已检测"),
        .agentCacheCount: ("%d folders", "%d 个目录"),

        .hardware: ("Hardware", "硬件"),
        .hardwareHint: ("HID thermal sensors, IOAccelerator, AppleSmartBattery, AppleSMC and sysctl, sampled locally.", "HID 温度传感器、IOAccelerator、AppleSmartBattery、AppleSMC 与 sysctl，本地采样。"),
        .hardwareSampling: ("Sampling hardware…", "正在采集硬件数据…"),
        .hardwareUnavailable: ("Unavailable", "不可用"),
        .hardwareRefresh: ("Refresh", "刷新"),
        .thermalAndFans: ("Thermal & fans", "温度与风扇"),
        .fans: ("Fans", "风扇"),
        .fanUnavailable: ("Fan RPM unavailable", "风扇转速不可用"),
        .cpuDieMax: ("CPU / PMU die max", "CPU / PMU 核心最高"),
        .gpuDieMax: ("GPU / PMU2 die max", "GPU / PMU2 核心最高"),
        .ssdTemperature: ("NAND / SSD", "NAND / SSD"),
        .batteryTemperature: ("Battery", "电池"),
        .temperatureSensors: ("Temperature sensors", "温度传感器"),
        .smcFanSensors: ("SMC fan sensors", "SMC 风扇传感器"),
        .noTemperatureSensors: ("No HID temperature sensors found", "未找到 HID 温度传感器"),
        .batteryHealth: ("Battery health", "电池健康"),
        .cycleCount: ("Cycle count", "循环次数"),
        .designCapacity: ("Design capacity", "设计容量"),
        .maxCapacity: ("Current max capacity", "当前最大容量"),
        .voltage: ("Voltage", "电压"),
        .amperage: ("Current", "电流"),
        .power: ("Power", "功率"),
        .adapter: ("Adapter", "适配器"),
        .condition: ("Condition", "状态"),
        .powerSource: ("Power source", "电源"),
        .gpuDisplay: ("GPU & display", "GPU 与显示"),
        .utilization: ("Device utilization", "设备利用率"),
        .rendererUtilization: ("Renderer utilization", "渲染器利用率"),
        .tilerUtilization: ("Tiler utilization", "光栅化利用率"),
        .gpuMemory: ("GPU memory in use", "GPU 占用内存"),
        .perCoreLoad: ("Per-core load", "各核心负载"),
        .loadAverage: ("Load average", "平均负载"),
        .uptimeLabel: ("Uptime", "运行时间"),
        .compressedMemory: ("Compressed memory", "压缩内存"),
        .swapMemory: ("Swap", "交换空间"),
        .hardwareModel: ("Model", "型号"),
        .hardwareChip: ("Chip", "芯片"),
        .hardwareCores: ("Cores", "核心"),
        .hardwarePerformance: ("P-cores", "性能核心"),
        .hardwareEfficiency: ("E-cores", "能效核心"),
        .hardwareOS: ("macOS", "macOS"),
        .hardwareBuild: ("OS build", "系统构建"),
        .hardwareKernel: ("Kernel", "内核"),
        .hardwareArchitecture: ("Architecture", "架构"),
        .hardwareDisplay: ("Display", "显示器"),
        .lowPowerModeOn: ("Low Power Mode on", "低电量模式已开启"),
        .lowPowerModeOff: ("Low Power Mode off", "低电量模式已关闭"),
        .thermalNominal: ("Nominal", "正常"),
        .thermalFair: ("Fair", "偏高"),
        .thermalSerious: ("Serious", "严重"),
        .thermalCritical: ("Critical", "临界"),
        .thermalUnknown: ("Unknown", "未知"),
        .hardwareTimeRemaining: ("Time remaining", "剩余时间"),

        .hardwareSensorSummary: ("%d sensors · %d cores", "%d 个传感器 · %d 个核心"),
        .socPower: ("SoC power", "SoC 功耗"),
        .powerCpu: ("CPU", "CPU"),
        .powerGpu: ("GPU", "GPU"),
        .powerAne: ("ANE", "ANE"),
        .powerDram: ("DRAM", "DRAM"),
        .powerTotal: ("SoC total", "SoC 合计"),
        .fanNeedsAdmin: ("Fan keys need root on this macOS build. One administrator-approved SMC read fills them in.", "此 macOS 版本读取风扇键值需要 root。经管理员授权一次 SMC 读取即可填充。"),
        .fanUnlock: ("Read fan RPM", "读取风扇转速"),
        .fanAdminSample: ("root sample · %@", "root 采样 · %@"),
        .fanProbeFailed: ("Fan read failed: %@", "读取风扇失败：%@"),
        .fanProbeUnsupported: ("Fan RPM is not exposed by this Mac.", "此 Mac 未提供风扇转速。"),

        .usedLabel: ("used", "已用"),
        .freeLabel: ("free", "可用"),
        .swapTotalLabel: ("swap total", "交换总容量"),
        .diskTotalLabel: ("disk total", "磁盘总量"),
        .allocatedLabel: ("allocated", "已分配"),
        .physicalCoresFormat: ("%d physical", "%d 物理核心"),
        .hardwareHidSensors: ("%d HID sensors", "%d 个 HID 传感器"),
        .acPower: ("AC power", "电源供电"),
        .onBattery: ("on battery", "电池供电"),
        .chargingLabel: ("charging", "充电中"),
        .gpuCoresLabel: ("GPU cores", "GPU 核心"),
        .batteryGood: ("Good", "良好"),
        .batteryService: ("Service", "需维修"),
        .powerWindow: ("IOReport · Energy Model · %.1f s window", "IOReport · Energy Model · %.1f 秒窗口")
    ]
}

import AppKit
import Combine
import Foundation
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    let paths: AppPaths

    /// Set only by the documentation screenshot runner so both languages can be
    /// captured from one binary without touching the user's configuration.
    var languageOverride: ResolvedLanguage?

    @Published private(set) var config: AppConfig
    @Published private(set) var targets: [ScanTarget] = []
    @Published private(set) var apks: [ApkFile] = []
    @Published private(set) var scanning = false
    @Published private(set) var scanProgress = ScanProgress()
    @Published private(set) var lastScanAt: Date?
    @Published private(set) var runningHabits: Set<ProcessHabit> = []
    @Published private(set) var busyTargets: Set<UUID> = []
    @Published private(set) var sweeping = false
    @Published private(set) var toast: ToastMessage?
    @Published private(set) var menuBarTitle = "—"
    @Published private(set) var systemSnapshot: SystemSnapshot?
    @Published private(set) var systemHistory: [SystemHistoryPoint] = []
    @Published private(set) var isRefreshingSystem = false
    @Published private(set) var agentStatuses: [AgentStatus] = []

    @Published var filter: FilterGroup = .all
    @Published var searchText = ""
    @Published var confirmingTargetID: UUID?
    @Published var apkListExpanded = false
    @Published var apkConfirming = false

    var openSettingsAction: (() -> Void)?
    var openExpandedAction: (() -> Void)?
    var openActivityAction: (() -> Void)?
    var openAgentsAction: (() -> Void)?
    var openHardwareAction: (() -> Void)?

    private let configStore: ConfigStore
    private var scanTask: Task<Void, Never>?
    private var processTask: Task<Void, Never>?
    private var toastTask: Task<Void, Never>?
    private var scanQueued = false
    private var cleanEngine: CleanEngine?
    private let systemSampler = SystemSampler()
    private var monitorTask: Task<Void, Never>?
    private var monitorConsumers = 0
    private var agentTask: Task<Void, Never>?

    init(paths: AppPaths = .live) {
        let store = ConfigStore(paths: paths)
        self.paths = paths
        self.configStore = store
        self.config = store.load()
        try? paths.prepare()
    }

    deinit {
        scanTask?.cancel()
        processTask?.cancel()
        toastTask?.cancel()
        monitorTask?.cancel()
        agentTask?.cancel()
    }

    // MARK: - Derived state

    var language: ResolvedLanguage { languageOverride ?? config.language.resolve() }

    var totalReclaimable: Int64 {
        targets.filter { $0.action.isCleanable }.reduce(0) { $0 + $1.bytes }
    }

    var apkTotalBytes: Int64 {
        apks.reduce(0) { $0 + $1.bytes }
    }

    var apkProjectCount: Int {
        Set(apks.map { $0.project }).count
    }

    var filteredTargets: [ScanTarget] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return targets.filter { target in
            guard filter.includes(target.ecosystem) else { return false }
            guard !query.isEmpty else { return true }
            return target.title.lowercased().contains(query) || target.path.lowercased().contains(query)
        }
    }

    var sections: [TargetSection] {
        let filtered = filteredTargets
        return Ecosystem.allCases.compactMap { ecosystem in
            let items = filtered
                .filter { $0.ecosystem == ecosystem }
                .sorted { $0.bytes > $1.bytes }
            guard !items.isEmpty else { return nil }
            return TargetSection(ecosystem: ecosystem, targets: items)
        }
    }

    func count(for group: FilterGroup) -> Int {
        targets.filter { group.includes($0.ecosystem) }.count
    }

    var cleanableCount: Int {
        targets.filter { $0.action.isCleanable }.count
    }

    var scanProgressDetail: String {
        f(.scanProgressDetail, scanProgress.completed, scanProgress.total, scanProgress.itemsFound)
    }

    var totalDetail: String {
        f(
            .totalDetail,
            cleanableCount,
            ByteFormat.exact(totalReclaimable)
        )
    }

    var apkDetail: String {
        f(.apkDetail, apks.count, ByteFormat.exact(apkTotalBytes), apkProjectCount)
    }

    func targetSizeDetail(_ target: ScanTarget) -> String {
        if target.action.isDocker {
            return f(.dockerSizeDetail, ByteFormat.exact(target.bytes))
        }
        let modified = target.modifiedAt.map { DateText.exact($0, language: language) } ?? "—"
        return f(
            .targetSizeDetail,
            target.fileCount,
            ByteFormat.exact(target.bytes),
            modified
        )
    }

    var scanAgeText: String {
        guard let lastScanAt else { return t(.neverScanned) }
        if Date().timeIntervalSince(lastScanAt) < 60 {
            return t(.scannedJustNow)
        }
        return f(.scanAge, RelativeTime.string(since: lastScanAt, language: language))
    }

    func t(_ key: TextKey) -> String {
        L10n.text(key, language)
    }

    func f(_ key: TextKey, _ arguments: CVarArg...) -> String {
        String(format: L10n.text(key, language), arguments: arguments)
    }

    func warningHabit(for target: ScanTarget) -> ProcessHabit? {
        runningHabits.first { $0.applies(to: target.ecosystem) }
    }

    func habitLabel(_ habit: ProcessHabit) -> String {
        t(habit.labelKey)
    }

    func tierLabel(_ tier: SafetyTier) -> String {
        t(tier.labelKey)
    }

    // MARK: - Scanning

    func rescan() {
        if scanning {
            scanQueued = true
            return
        }
        scanning = true
        scanQueued = false
        scanProgress = ScanProgress(completed: 0, total: ScanRunner.providerCount, itemsFound: 0)
        let home = paths.home
        let workspaceRoots = config.resolvedWorkspaceRoots(home: home)
        let exclusions = config.resolvedExclusions(home: home)

        scanTask?.cancel()
        scanTask = Task { [weak self] in
            guard let self else { return }
            let context = await Task.detached(priority: .userInitiated) {
                ScanContext(home: home, workspaceRoots: workspaceRoots, exclusions: exclusions)
            }.value

            var collectedTargets: [ScanTarget] = []
            var collectedApks: [ApkFile] = []
            await ScanRunner.run(context: context) { batch, progress in
                collectedTargets.append(contentsOf: batch.targets)
                collectedApks.append(contentsOf: batch.apks)
                await MainActor.run {
                    self.scanProgress = progress
                }
            }
            self.applyScanResults(targets: collectedTargets, apks: collectedApks)
        }
        updateMenuBar()
    }

    func rescanIfNeeded() {
        refreshProcesses()
        guard config.rescanOnOpen else { return }
        if let lastScanAt, Date().timeIntervalSince(lastScanAt) < 300 { return }
        rescan()
    }

    private func applyScanResults(targets: [ScanTarget], apks: [ApkFile]) {
        var seenTargets = Set<String>()
        let uniqueTargets = targets.filter { seenTargets.insert($0.path.lowercased()).inserted }
        var seenApks = Set<String>()
        let uniqueApks = apks.filter { seenApks.insert($0.path.lowercased()).inserted }

        let sortedTargets = uniqueTargets.sorted { lhs, rhs in
            let left = Ecosystem.allCases.firstIndex(of: lhs.ecosystem) ?? 0
            let right = Ecosystem.allCases.firstIndex(of: rhs.ecosystem) ?? 0
            if left != right { return left < right }
            return lhs.bytes > rhs.bytes
        }
        let sortedApks = uniqueApks.sorted { $0.bytes > $1.bytes }

        withAnimation(.easeOut(duration: 0.2)) {
            self.targets = sortedTargets
            self.apks = sortedApks
        }
        busyTargets.removeAll()
        confirmingTargetID = nil
        if sortedApks.isEmpty {
            apkListExpanded = false
            apkConfirming = false
        }
        scanning = false
        lastScanAt = Date()
        updateMenuBar()
        refreshAgents()
        if scanQueued {
            scanQueued = false
            rescan()
        }
    }

    func updateMenuBar() {
        if targets.isEmpty {
            menuBarTitle = scanning ? "…" : "0 B"
            return
        }
        menuBarTitle = ByteFormat.compact(totalReclaimable)
    }

    // MARK: - Cleaning

    func clean(_ target: ScanTarget) {
        guard target.action.isCleanable, !busyTargets.contains(target.id) else { return }
        if config.strictProcessGuard, let habit = warningHabit(for: target) {
            showToast(f(.processBlocked, habitLabel(habit)), kind: .failure)
            return
        }
        confirmingTargetID = nil
        busyTargets.insert(target.id)
        if target.requiresAdmin {
            NSApp.activate(ignoringOtherApps: true)
        }
        let method = config.deletionMethod

        Task { [weak self] in
            guard let self else { return }
            let engine = await self.cleaner()
            do {
                let receipt = try await Task.detached(priority: .userInitiated) {
                    try engine.clean(target: target, method: method)
                }.value
                self.busyTargets.remove(target.id)
                self.apply(receipt: receipt, target: target)
            } catch {
                self.busyTargets.remove(target.id)
                if let refusal = error as? CleanRefusal, case .authorizationCancelled = refusal {
                    self.showToast(self.t(.authorizationCancelled), kind: .warning)
                } else {
                    self.showToast(self.f(.cleanFailed, error.localizedDescription), kind: .failure)
                }
            }
        }
    }

    func deleteApk(_ apk: ApkFile) {
        guard !sweeping else { return }
        deleteAPKs([apk], rescanAfter: true)
    }

    func sweepAllApks() {
        guard !sweeping, !apks.isEmpty else { return }
        apkConfirming = false
        deleteAPKs(apks, rescanAfter: true)
    }

    private func deleteAPKs(_ list: [ApkFile], rescanAfter: Bool) {
        guard !list.isEmpty, !sweeping else { return }
        sweeping = true
        let method = config.deletionMethod

        Task { [weak self] in
            guard let self else { return }
            let engine = await self.cleaner()
            let result = await Task.detached(priority: .userInitiated) {
                engine.sweep(apks: list, method: method)
            }.value
            self.apply(sweep: result)
            self.sweeping = false
            if rescanAfter {
                self.rescan()
            }
        }
    }

    private func apply(receipt: CleanReceipt, target: ScanTarget) {
        switch target.action {
        case .delete:
            withAnimation(.easeInOut(duration: 0.2)) {
                targets.removeAll { $0.id == target.id }
            }
            let message: String
            let precise = ByteFormat.precise(receipt.bytes)
            let exact = ByteFormat.exact(receipt.bytes)
            if receipt.method == .trash {
                message = f(.trashedExact, precise, exact)
            } else {
                message = f(.freedExact, precise, exact)
            }
            showToast(message, kind: .success)
            updateMenuBar()
            refreshAgents()
        case .dockerBuilderPrune, .dockerImagePrune, .dockerContainerPrune, .dockerUnusedImages:
            let message = receipt.bytes > 0
                ? f(.freedExact, ByteFormat.precise(receipt.bytes), ByteFormat.exact(receipt.bytes))
                : t(.dockerPruned)
            showToast(message, kind: .success)
            rescan()
        case .inspect:
            break
        }
    }

    private func apply(sweep result: SweepResult) {
        let removed = Set(result.removed.map { $0.path.lowercased() })
        withAnimation(.easeInOut(duration: 0.2)) {
            apks.removeAll { removed.contains($0.path.lowercased()) }
        }
        if apks.isEmpty {
            apkListExpanded = false
            apkConfirming = false
        }

        if result.failures.isEmpty {
            showToast(
                f(.apkSwept, result.removedCount, ByteFormat.precise(result.bytes)),
                kind: .success
            )
        } else if result.removedCount > 0 {
            showToast(
                f(.apkSweepPartial, result.removedCount, result.failures.count),
                kind: .warning
            )
        } else {
            showToast(f(.cleanFailed, result.failures.first ?? ""), kind: .failure)
        }
        updateMenuBar()
    }

    private func cleaner() async -> CleanEngine {
        if let cleanEngine { return cleanEngine }
        let paths = self.paths
        let roots = config.resolvedWorkspaceRoots(home: paths.home)
        let engine = await Task.detached(priority: .userInitiated) {
            CleanEngine(paths: paths, workspaceRoots: roots)
        }.value
        cleanEngine = engine
        return engine
    }

    // MARK: - Processes

    func startProcessMonitoring() {
        refreshProcesses()
        processTask?.cancel()
        processTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 20_000_000_000)
                guard let self else { return }
                self.refreshProcesses()
            }
        }
    }

    private func refreshProcesses() {
        let model = self
        Task.detached(priority: .utility) {
            let habits = ProcessWatcher.snapshot()
            await model.setRunningHabits(habits)
        }
    }

    private func setRunningHabits(_ habits: Set<ProcessHabit>) {
        runningHabits = habits
    }

    // MARK: - Configuration

    func binding<T>(_ keyPath: WritableKeyPath<AppConfig, T>) -> Binding<T> {
        Binding(
            get: { self.config[keyPath: keyPath] },
            set: { value in
                self.updateConfig { $0[keyPath: keyPath] = value }
            }
        )
    }

    func updateConfig(_ mutate: (inout AppConfig) -> Void) {
        let previous = config
        var updated = config
        mutate(&updated)
        guard updated != previous else { return }
        config = updated
        if !configStore.save(updated) {
            showToast(f(.cleanFailed, paths.configFile.path), kind: .failure)
        }

        if updated.workspaceRoots != previous.workspaceRoots || updated.exclusions != previous.exclusions {
            cleanEngine = nil
            rescan()
        }
        if updated.monitorInterval != previous.monitorInterval, monitorConsumers > 0 {
            startMonitoringLoop()
        }
        updateMenuBar()
    }

    func addWorkspaceRoot(_ url: URL) {
        let value = PathTools.contract(url, home: paths.home)
        updateConfig { config in
            if !config.workspaceRoots.contains(value) {
                config.workspaceRoots.append(value)
            }
        }
    }

    func removeWorkspaceRoot(_ value: String) {
        updateConfig { $0.workspaceRoots.removeAll { $0 == value } }
    }

    func addExclusion(_ url: URL) {
        let value = PathTools.contract(url, home: paths.home)
        updateConfig { config in
            if !config.exclusions.contains(value) {
                config.exclusions.append(value)
            }
        }
    }

    func removeExclusion(_ value: String) {
        updateConfig { $0.exclusions.removeAll { $0 == value } }
    }

    func resetDefaults() {
        config = .defaults
        configStore.save(config)
        cleanEngine = nil
        showToast(t(.done), kind: .success)
        rescan()
    }

    // MARK: - Actions

    func openSettings() { openSettingsAction?() }
    func openExpanded() { openExpandedAction?() }
    func openActivity() { openActivityAction?() }
    func openAgents() {
        refreshAgents()
        openAgentsAction?()
    }

    func openHardware() {
        openHardwareAction?()
    }

    /// Re-samples installed/running AI tools and joins the result with the
    /// cache targets produced by the last scan.
    func refreshAgents() {
        let home = paths.home
        let targets = self.targets
        agentTask?.cancel()
        agentTask = Task { [weak self] in
            let statuses = await Task.detached(priority: .utility) {
                let snapshots = AgentDetector.snapshots(home: home)
                return AgentCatalog.statuses(home: home, snapshots: snapshots, targets: targets)
            }.value
            guard let self, !Task.isCancelled else { return }
            self.agentStatuses = statuses
        }
    }

    func cacheTargets(for agent: AgentStatus) -> [ScanTarget] {
        let ids = Set(agent.caches.compactMap(\.targetID))
        return targets.filter { ids.contains($0.id) }
    }

    // MARK: - System monitoring

    func beginMonitoring() {
        monitorConsumers += 1
        guard monitorConsumers == 1 else { return }
        startMonitoringLoop()
    }

    func endMonitoring() {
        monitorConsumers = max(0, monitorConsumers - 1)
        guard monitorConsumers == 0 else { return }
        monitorTask?.cancel()
        monitorTask = nil
    }

    private func startMonitoringLoop() {
        monitorTask?.cancel()
        monitorTask = Task { [weak self] in
            guard let self else { return }
            await self.refreshSystemMetrics()
            while !Task.isCancelled {
                let seconds = max(1, self.config.monitorInterval.seconds)
                do {
                    try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                } catch {
                    return
                }
                await self.refreshSystemMetrics()
            }
        }
    }

    private func refreshSystemMetrics() async {
        guard !isRefreshingSystem else { return }
        isRefreshingSystem = true
        let sampler = systemSampler
        let snapshot = await Task.detached(priority: .utility) {
            await sampler.sample()
        }.value
        systemSnapshot = snapshot
        systemHistory.append(SystemHistoryPoint(
            cpu: snapshot.cpuPercent / 100,
            memory: snapshot.memory.fraction,
            storage: snapshot.storage.fraction
        ))
        if systemHistory.count > 60 {
            systemHistory.removeFirst(systemHistory.count - 60)
        }
        isRefreshingSystem = false
    }

    var systemUpdatedText: String {
        guard let date = systemSnapshot?.sampledAt else { return t(.neverScanned) }
        return f(.updatedAt, RelativeTime.string(since: date, language: language))
    }

    func openAuditLog() {
        let log = AuditLog(paths: paths)
        log.touch()
        NSWorkspace.shared.open(paths.auditLogFile)
    }

    func openConfigFolder() {
        try? paths.prepare()
        NSWorkspace.shared.open(paths.configDirectory)
    }

    func reveal(path: String) {
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
    }

    func copy(path: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(path, forType: .string)
        showToast(t(.copied), kind: .success)
    }

    func showToast(_ text: String, kind: ToastMessage.Kind) {
        let message = ToastMessage(text: text, kind: kind)
        toast = message
        toastTask?.cancel()
        toastTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            guard !Task.isCancelled else { return }
            guard let self, self.toast?.id == message.id else { return }
            self.toast = nil
        }
    }
}

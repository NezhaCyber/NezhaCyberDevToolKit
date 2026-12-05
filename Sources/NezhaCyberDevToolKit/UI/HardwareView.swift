import SwiftUI

@MainActor
final class HardwareViewModel: ObservableObject {
    @Published private(set) var snapshot: HardwareSnapshot?
    /// Fan readings pulled through the one-shot root SMC probe.
    @Published private(set) var adminFans: FanTelemetry?
    @Published private(set) var adminFanDate: Date?
    @Published private(set) var fanProbeError: String?
    @Published private(set) var isProbingFans = false

    private let sampler = HardwareSampler()
    private var loop: Task<Void, Never>?

    /// Native SMC fan read if the process may see it, otherwise whatever the
    /// administrator-assisted probe returned last.
    var fans: FanTelemetry? {
        if let adminFans, adminFans.available { return adminFans }
        return snapshot?.fans
    }

    func requestFanProbe() {
        guard !isProbingFans else { return }
        isProbingFans = true
        fanProbeError = nil
        Task { [weak self] in
            let outcome: Result<FanTelemetry, Error> = await Task.detached(priority: .userInitiated) {
                do {
                    return .success(try FanProbe.adminRead())
                } catch {
                    return .failure(error)
                }
            }.value
            guard let self else { return }
            self.isProbingFans = false
            switch outcome {
            case .success(let telemetry):
                self.adminFans = telemetry
                self.adminFanDate = Date()
            case .failure(let error):
                self.fanProbeError = error.localizedDescription
            }
        }
    }

    func start() {
        guard loop == nil else { return }
        loop = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let sample = await Task.detached(priority: .utility) {
                    await self.sampler.sample()
                }.value
                guard !Task.isCancelled else { return }
                self.snapshot = sample
                try? await Task.sleep(nanoseconds: 2_000_000_000)
            }
        }
    }

    func stop() {
        loop?.cancel()
        loop = nil
    }

    func refresh() {
        Task { [weak self] in
            guard let self else { return }
            let sample = await Task.detached(priority: .userInitiated) {
                await self.sampler.sample()
            }.value
            self.snapshot = sample
        }
    }
}

struct HardwareView: View {
    @ObservedObject var model: AppModel
    @StateObject private var viewModel = HardwareViewModel()

    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 14) {
                if let snapshot = viewModel.snapshot {
                    header(snapshot)
                    thermalCard(snapshot)
                    socPowerCard(snapshot)
                    HStack(alignment: .top, spacing: 14) {
                        cpuCard(snapshot)
                        gpuCard(snapshot)
                    }
                    HStack(alignment: .top, spacing: 14) {
                        memoryCard(snapshot)
                        powerCard(snapshot)
                    }
                    sensorCard(snapshot)
                    identityCard(snapshot)
                } else {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text(model.t(.hardwareSampling))
                            .font(Typography.caption(11))
                            .foregroundColor(Palette.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 220)
                }
            }
            .padding(20)
            .frame(maxWidth: 1000)
            .frame(maxWidth: .infinity)
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .frame(minWidth: 800, minHeight: 640)
        .onAppear { viewModel.start() }
        .onDisappear { viewModel.stop() }
    }

    private func header(_ snapshot: HardwareSnapshot) -> some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(snapshot.identity.modelName)
                    .font(Typography.title(23, weight: .semibold))
                    .foregroundColor(Palette.ink)
                Text("\(snapshot.identity.modelIdentifier) · \(snapshot.identity.chip)")
                    .font(Typography.mono(11))
                    .foregroundColor(Palette.secondary)
                Text(model.t(.hardwareHint))
                    .font(Typography.caption(10))
                    .foregroundColor(Palette.tertiary)
                    .padding(.top, 2)
            }
            Spacer(minLength: 12)
            VStack(alignment: .trailing, spacing: 7) {
                Button {
                    viewModel.refresh()
                } label: {
                    Label(model.t(.hardwareRefresh), systemImage: "arrow.clockwise")
                        .font(Typography.caption(10.5, weight: .medium))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                HStack(spacing: 6) {
                    ThermalBadge(text: thermalText(snapshot.thermal), color: thermalColor(snapshot.thermal))
                    Text(snapshot.lowPowerMode ? model.t(.lowPowerModeOn) : model.t(.lowPowerModeOff))
                        .font(Typography.caption(9))
                        .foregroundColor(Palette.tertiary)
                }
                Text(model.f(.updatedAt, RelativeTime.string(since: snapshot.sampledAt, language: model.language)))
                    .font(Typography.caption(9))
                    .foregroundColor(Palette.tertiary)
            }
        }
    }

    private func thermalCard(_ snapshot: HardwareSnapshot) -> some View {
        let fans = viewModel.fans ?? snapshot.fans
        return HardwareCard(
            title: model.t(.thermalAndFans),
            subtitle: model.f(.hardwareSensorSummary, snapshot.temperatures.count, snapshot.cores.count)
        ) {
            HStack(spacing: 8) {
                temperatureTile(
                    title: model.t(.cpuDieMax),
                    value: snapshot.cpuTemperature,
                    detail: "PMU tdie*"
                )
                temperatureTile(
                    title: model.t(.gpuDieMax),
                    value: snapshot.gpuTemperature,
                    detail: "PMU2 tdie*"
                )
                temperatureTile(
                    title: model.t(.ssdTemperature),
                    value: snapshot.ssdTemperature,
                    detail: "NAND CH*"
                )
                temperatureTile(
                    title: model.t(.batteryTemperature),
                    value: snapshot.batteryTemperature,
                    detail: "gas gauge"
                )
                fanTile(fans)
            }

            if fans.available {
                fanList(fans)
            } else {
                fanUnlockRow()
            }
        }
    }

    /// One row per fan with min/max/target limits, when an SMC read succeeded.
    @ViewBuilder
    private func fanList(_ fans: FanTelemetry) -> some View {
        VStack(spacing: 0) {
            ForEach(fans.fans) { fan in
                HStack(spacing: 8) {
                    Text("F\(fan.index)Ac")
                        .font(Typography.mono(9.5))
                        .foregroundColor(Palette.secondary)
                    Text("\(Int(fan.currentRPM.rounded())) RPM")
                        .font(Typography.number(12))
                        .foregroundColor(Palette.ink)
                    Spacer()
                    if let target = fan.targetRPM {
                        Text("target \(Int(target.rounded()))")
                            .font(Typography.caption(9))
                            .foregroundColor(Palette.tertiary)
                    }
                    if let min = fan.minRPM, let max = fan.maxRPM {
                        Text("min \(Int(min.rounded())) · max \(Int(max.rounded()))")
                            .font(Typography.caption(9))
                            .foregroundColor(Palette.tertiary)
                    }
                }
                .padding(.vertical, 4)
            }
            if let date = viewModel.adminFanDate {
                HStack {
                    Text(model.f(.fanAdminSample, DateText.exact(date, language: model.language)))
                        .font(Typography.caption(8.5))
                        .foregroundColor(Palette.tertiary)
                    Spacer()
                    Text("SMC FNum / F0Ac")
                        .font(Typography.mono(8))
                        .foregroundColor(Palette.tertiary)
                }
            }
        }
    }

    /// Fan RPM is behind a privileged SMC read on current macOS builds, so the
    /// window offers an explicit, opt-in authorization prompt.
    private func fanUnlockRow() -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 8) {
                Image(systemName: "lock.shield")
                    .font(.system(size: 10))
                    .foregroundColor(Palette.tertiary)
                Text(model.t(.fanNeedsAdmin))
                    .font(Typography.caption(9.5))
                    .foregroundColor(Palette.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                if viewModel.isProbingFans {
                    ProgressView().controlSize(.small)
                }
                Button {
                    viewModel.requestFanProbe()
                } label: {
                    Label(model.t(.fanUnlock), systemImage: "key.horizontal")
                        .font(Typography.caption(10, weight: .medium))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(viewModel.isProbingFans)
            }
            if let error = viewModel.fanProbeError {
                Text(model.f(.fanProbeFailed, error))
                    .font(Typography.caption(9))
                    .foregroundColor(Palette.danger)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// Unprivileged chip power from the IOReport energy counters.
    private func socPowerCard(_ snapshot: HardwareSnapshot) -> some View {
        HardwareCard(
            title: model.t(.socPower),
            subtitle: snapshot.power.map { powerSubtitle($0) } ?? "IOReport · Energy Model"
        ) {
            if let power = snapshot.power {
                HStack(spacing: 8) {
                    metricTile(
                        title: model.t(.powerCpu),
                        value: watts(power.cpuWatts),
                        detail: "CPU Energy",
                        color: Palette.accent
                    )
                    metricTile(
                        title: model.t(.powerGpu),
                        value: watts(power.gpuWatts),
                        detail: "GPU Energy",
                        color: Palette.success
                    )
                    metricTile(
                        title: model.t(.powerAne),
                        value: watts(power.aneWatts),
                        detail: "ANE",
                        color: Palette.warning
                    )
                    metricTile(
                        title: model.t(.powerDram),
                        value: watts(power.dramWatts),
                        detail: "DRAM",
                        color: Palette.secondary
                    )
                    metricTile(
                        title: model.t(.powerTotal),
                        value: watts(power.totalWatts),
                        detail: "+DCS \(watts(power.dcsWatts))",
                        color: Palette.ink
                    )
                }
                powerBar(power)
            } else {
                HStack(spacing: 8) {
                    Text(model.t(.hardwareSampling))
                        .font(Typography.caption(10))
                        .foregroundColor(Palette.tertiary)
                    Spacer()
                    Text("IOReportCopyChannelsInGroup")
                        .font(Typography.mono(8))
                        .foregroundColor(Palette.tertiary)
                }
            }
        }
    }

    private func powerBar(_ power: PowerTelemetry) -> some View {
        let total = max(power.totalWatts, 0.0001)
        let segments: [(Color, Double)] = [
            (Palette.accent, power.cpuWatts / total),
            (Palette.success, power.gpuWatts / total),
            (Palette.warning, power.aneWatts / total),
            (Palette.secondary.opacity(0.55), power.dramWatts / total),
            (Palette.tertiary.opacity(0.4), power.dcsWatts / total)
        ]
        return PowerBar(segments: segments)
            .frame(height: 5)
            .padding(.top, 2)
    }

    private func powerSubtitle(_ power: PowerTelemetry) -> String {
        model.f(.powerWindow, power.window)
    }

    private func watts(_ value: Double) -> String {
        if value >= 10 { return String(format: "%.1f W", value) }
        if value >= 1 { return String(format: "%.2f W", value) }
        return String(format: "%.0f mW", value * 1000)
    }

    private func cpuCard(_ snapshot: HardwareSnapshot) -> some View {
        HardwareCard(title: "CPU", subtitle: snapshot.identity.chip) {
            HStack(spacing: 8) {
                metricTile(
                    title: model.t(.hardwareCores),
                    value: "\(snapshot.identity.logicalCores)",
                    detail: model.f(.physicalCoresFormat, snapshot.identity.physicalCores),
                    color: Palette.accent
                )
                metricTile(
                    title: model.t(.hardwarePerformance),
                    value: snapshot.identity.performanceCores.map(String.init) ?? "—",
                    detail: "perflevel0",
                    color: Palette.success
                )
                metricTile(
                    title: model.t(.hardwareEfficiency),
                    value: snapshot.identity.efficiencyCores.map(String.init) ?? "—",
                    detail: "perflevel1",
                    color: Palette.warning
                )
                metricTile(
                    title: model.t(.loadAverage),
                    value: String(format: "%.2f", snapshot.loadAverage.first ?? 0),
                    detail: loadAverageDetail(snapshot.loadAverage),
                    color: Palette.accent
                )
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(model.t(.perCoreLoad))
                    .font(Typography.caption(9, weight: .medium))
                    .foregroundColor(Palette.tertiary)
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 105), spacing: 6)],
                    alignment: .leading,
                    spacing: 5
                ) {
                    ForEach(snapshot.cores) { core in
                        HStack(spacing: 4) {
                            Text("C\(core.index + 1)")
                                .font(Typography.mono(8.5))
                                .foregroundColor(Palette.tertiary)
                                .frame(width: 18, alignment: .leading)
                                .help("logical CPU \(core.index) · host_processor_info")
                            ProgressView(value: core.usage)
                                .progressViewStyle(.linear)
                            Text("\(Int((core.usage * 100).rounded()))%")
                                .font(Typography.mono(8.5))
                                .foregroundColor(Palette.secondary)
                                .frame(width: 28, alignment: .trailing)
                        }
                    }
                }
            }
        }
    }

    private func gpuCard(_ snapshot: HardwareSnapshot) -> some View {
        HardwareCard(title: model.t(.gpuDisplay), subtitle: snapshot.identity.gpuName) {
            VStack(alignment: .leading, spacing: 8) {
                if let gpu = snapshot.gpu {
                    utilizationRow(model.t(.utilization), gpu.utilizationPercent)
                    utilizationRow(model.t(.rendererUtilization), gpu.rendererUtilizationPercent)
                    utilizationRow(model.t(.tilerUtilization), gpu.tilerUtilizationPercent)
                    HStack(spacing: 6) {
                        Text(model.t(.gpuMemory))
                            .font(Typography.caption(9))
                            .foregroundColor(Palette.tertiary)
                        Spacer()
                        Text(gpu.inUseMemoryBytes.map(ByteFormat.precise) ?? "—")
                            .font(Typography.number(10.5))
                            .foregroundColor(Palette.ink)
                    }
                    if let allocated = gpu.allocatedMemoryBytes {
                        Text("\(model.t(.allocatedLabel)) \(ByteFormat.precise(allocated))")
                            .font(Typography.caption(8.5))
                            .foregroundColor(Palette.tertiary)
                    }
                } else {
                    Text(model.t(.hardwareUnavailable))
                        .font(Typography.caption(10.5))
                        .foregroundColor(Palette.tertiary)
                }
                Divider().opacity(0.5)
                HStack(spacing: 6) {
                    Text(model.t(.hardwareDisplay))
                        .font(Typography.caption(9))
                        .foregroundColor(Palette.tertiary)
                    Spacer()
                    Text(snapshot.identity.displaySummary)
                        .font(Typography.mono(9.5))
                        .foregroundColor(Palette.secondary)
                        .lineLimit(1)
                }
                if let cores = snapshot.identity.gpuCores {
                    HStack {
                        Text(model.t(.gpuCoresLabel))
                            .font(Typography.caption(9))
                            .foregroundColor(Palette.tertiary)
                        Spacer()
                        Text("\(cores)")
                            .font(Typography.number(10.5))
                            .foregroundColor(Palette.ink)
                    }
                }
            }
        }
    }

    private func memoryCard(_ snapshot: HardwareSnapshot) -> some View {
        HardwareCard(title: model.t(.memory), subtitle: ByteFormat.precise(snapshot.memory.totalBytes)) {
            let fraction = snapshot.memory.totalBytes > 0
                ? Double(snapshot.memory.usedBytes) / Double(snapshot.memory.totalBytes)
                : 0
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text("\(model.t(.usedLabel)) \(ByteFormat.precise(snapshot.memory.usedBytes))")
                        .font(Typography.number(11))
                        .foregroundColor(Palette.ink)
                    Spacer()
                    Text("\(Int((fraction * 100).rounded()))%")
                        .font(Typography.number(11))
                        .foregroundColor(Palette.secondary)
                }
                ProgressView(value: fraction)
                    .progressViewStyle(.linear)
                HStack {
                    detail(model.t(.compressedMemory), ByteFormat.precise(snapshot.memory.compressedBytes))
                    Spacer()
                    detail(model.t(.swapMemory), ByteFormat.precise(snapshot.memory.swapUsedBytes))
                }
                HStack {
                    detail(model.t(.freeLabel), ByteFormat.precise(max(0, snapshot.memory.totalBytes - snapshot.memory.usedBytes)))
                    Spacer()
                    detail(model.t(.swapTotalLabel), ByteFormat.precise(snapshot.memory.swapTotalBytes))
                }
                Divider().opacity(0.5)
                HStack {
                    detail(model.t(.storage), ByteFormat.precise(snapshot.storage.freeBytes) + " " + model.t(.freeLabel))
                    Spacer()
                    detail(model.t(.diskTotalLabel), ByteFormat.precise(snapshot.storage.totalBytes))
                }
            }
        }
    }

    private func powerCard(_ snapshot: HardwareSnapshot) -> some View {
        HardwareCard(
            title: model.t(.power),
            subtitle: snapshot.battery.isPluggedIn ? model.t(.acPower) : model.t(.onBattery)
        ) {
            let battery = snapshot.battery
            if battery.present {
                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Text("\(battery.percentage ?? 0)%")
                            .font(Typography.number(22))
                            .foregroundColor(Palette.ink)
                        if battery.isCharging {
                            Label(model.t(.chargingLabel), systemImage: "bolt.fill")
                                .font(Typography.caption(9))
                                .foregroundColor(Palette.success)
                        }
                        Spacer()
                        Text(battery.isPluggedIn ? model.t(.acPower) : model.t(.onBattery))
                            .font(Typography.caption(9))
                            .foregroundColor(Palette.tertiary)
                    }
                    ProgressView(value: Double(battery.percentage ?? 0) / 100)
                        .progressViewStyle(.linear)
                    HStack {
                        detail(model.t(.batteryHealth), battery.healthPercent.map { String(format: "%.1f%%", $0) } ?? "—")
                        Spacer()
                        detail(model.t(.cycleCount), battery.cycleCount.map(String.init) ?? "—")
                    }
                    HStack {
                        detail(model.t(.voltage), battery.voltageVolts.map { String(format: "%.2f V", $0) } ?? "—")
                        Spacer()
                        detail(model.t(.amperage), battery.amperageAmps.map { String(format: "%+.2f A", $0) } ?? "—")
                    }
                    HStack {
                        detail(model.t(.power), battery.powerWatts.map { String(format: "%.2f W", $0) } ?? "—")
                        Spacer()
                        detail(model.t(.batteryTemperature), battery.temperatureCelsius.map { String(format: "%.2f °C", $0) } ?? "—")
                    }
                    HStack {
                        detail(model.t(.designCapacity), battery.designCapacity.map { "\($0) mAh" } ?? "—")
                        Spacer()
                        detail(model.t(.maxCapacity), battery.maxCapacity.map { "\($0) mAh" } ?? "—")
                    }
                    Divider().opacity(0.5)
                    HStack {
                        detail(model.t(.adapter), battery.adapterName ?? "—")
                        Spacer()
                        detail("", battery.adapterWatts.map { "\($0) W" } ?? "—")
                    }
                    HStack {
                        detail(model.t(.condition), conditionText(battery.condition))
                        Spacer()
                        detail(model.t(.hardwareTimeRemaining), battery.timeRemainingMinutes.map { "\($0) min" } ?? "—")
                    }
                }
            } else {
                Text(model.t(.hardwareUnavailable))
                    .font(Typography.caption(10.5))
                    .foregroundColor(Palette.tertiary)
            }
        }
    }

    private func identityCard(_ snapshot: HardwareSnapshot) -> some View {
        HardwareCard(title: "SYSTEM", subtitle: "sysctl · system_profiler · ProcessInfo") {
            let identity = snapshot.identity
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 230), spacing: 6)],
                alignment: .leading,
                spacing: 5
            ) {
                identityRow(model.t(.hardwareModel), "\(identity.modelName) · \(identity.modelIdentifier)")
                identityRow(model.t(.hardwareChip), identity.chip)
                identityRow(model.t(.hardwareCores), "\(identity.physicalCores) physical / \(identity.logicalCores) logical")
                identityRow(model.t(.hardwareOS), "\(identity.osVersion) (\(identity.osBuild))")
                identityRow(model.t(.hardwareKernel), identity.kernel)
                identityRow(model.t(.hardwareArchitecture), identity.architecture)
                identityRow("Memory", ByteFormat.precise(identity.memoryBytes))
                identityRow(model.t(.uptimeLabel), uptime(snapshot.uptime))
            }
        }
    }

    private func sensorCard(_ snapshot: HardwareSnapshot) -> some View {
        HardwareCard(
            title: model.t(.temperatureSensors),
            subtitle: model.f(.hardwareHidSensors, snapshot.temperatures.count)
        ) {
            if snapshot.temperatures.isEmpty {
                Text(model.t(.noTemperatureSensors))
                    .font(Typography.caption(10.5))
                    .foregroundColor(Palette.tertiary)
            } else {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 148), spacing: 8)],
                    alignment: .leading,
                    spacing: 3
                ) {
                    ForEach(snapshot.temperatures) { sensor in
                        HStack(spacing: 5) {
                            Text(sensor.name)
                                .font(Typography.mono(8.5))
                                .foregroundColor(Palette.secondary)
                                .lineLimit(1)
                            Spacer(minLength: 2)
                            Text(String(format: "%.1f°C", sensor.celsius))
                                .font(Typography.number(9))
                                .foregroundColor(tempColor(sensor.celsius))
                        }
                    }
                }
            }
            if snapshot.fans.available {
                Divider().opacity(0.5)
                Text(model.t(.smcFanSensors))
                    .font(Typography.caption(9, weight: .medium))
                    .foregroundColor(Palette.tertiary)
                ForEach(snapshot.fans.fans) { fan in
                    HStack {
                        Text("F\(fan.index)Ac")
                            .font(Typography.mono(8.5))
                            .foregroundColor(Palette.secondary)
                        Spacer()
                        Text("\(Int(fan.currentRPM.rounded())) RPM")
                            .font(Typography.number(9))
                            .foregroundColor(Palette.ink)
                    }
                }
            }
        }
    }

    // MARK: - Components

    private func temperatureTile(title: String, value: Double?, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(Typography.caption(8.5, weight: .medium))
                .foregroundColor(Palette.tertiary)
                .lineLimit(1)
            Text(value.map { String(format: "%.1f °C", $0) } ?? "—")
                .font(Typography.number(15))
                .foregroundColor(value.map(tempColor) ?? Palette.tertiary)
                .lineLimit(1)
            Text(detail)
                .font(Typography.mono(8))
                .foregroundColor(Palette.tertiary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(9)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Palette.background.opacity(0.5))
        )
    }

    private func fanTile(_ fans: FanTelemetry) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(model.t(.fans))
                .font(Typography.caption(8.5, weight: .medium))
                .foregroundColor(Palette.tertiary)
                .lineLimit(1)
            if fans.available, let first = fans.fans.first {
                Text("\(Int(first.currentRPM.rounded())) RPM")
                    .font(Typography.number(15))
                    .foregroundColor(Palette.ink)
                    .lineLimit(1)
                Text(fans.fans.count == 1 ? "1 fan · SMC" : "\(fans.fans.count) fans · SMC")
                    .font(Typography.mono(8))
                    .foregroundColor(Palette.tertiary)
                    .lineLimit(1)
            } else {
                Text("—")
                    .font(Typography.number(15))
                    .foregroundColor(Palette.tertiary)
                Text("SMC · root")
                    .font(Typography.mono(8))
                    .foregroundColor(Palette.tertiary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(9)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Palette.background.opacity(0.5))
        )
    }

    private func metricTile(title: String, value: String, detail: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(Typography.caption(8.5, weight: .medium))
                .foregroundColor(Palette.tertiary)
                .lineLimit(1)
            Text(value)
                .font(Typography.number(15))
                .foregroundColor(color)
                .lineLimit(1)
            Text(detail)
                .font(Typography.caption(8))
                .foregroundColor(Palette.tertiary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(9)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Palette.background.opacity(0.5))
        )
    }

    private func utilizationRow(_ title: String, _ value: Double?) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(Typography.caption(9))
                .foregroundColor(Palette.secondary)
                .frame(width: 110, alignment: .leading)
            ProgressView(value: min(max((value ?? 0) / 100, 0), 1))
                .progressViewStyle(.linear)
            Text(value.map { "\(Int($0.rounded()))%" } ?? "—")
                .font(Typography.number(9.5))
                .foregroundColor(Palette.ink)
                .frame(width: 34, alignment: .trailing)
        }
    }

    private func conditionText(_ condition: String?) -> String {
        switch condition {
        case "Good": return model.t(.batteryGood)
        case "Service": return model.t(.batteryService)
        default: return condition ?? "—"
        }
    }

    private func detail(_ title: String, _ value: String) -> some View {
        HStack(spacing: 4) {
            Text(title)
                .font(Typography.caption(8.5))
                .foregroundColor(Palette.tertiary)
            Text(value)
                .font(Typography.number(9.5))
                .foregroundColor(Palette.ink)
        }
    }

    private func identityRow(_ title: String, _ value: String) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(Typography.caption(8.5))
                .foregroundColor(Palette.tertiary)
                .frame(width: 74, alignment: .leading)
            Text(value)
                .font(Typography.mono(9))
                .foregroundColor(Palette.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }

    private func thermalText(_ status: ThermalStatus) -> String {
        switch status {
        case .nominal: return model.t(.thermalNominal)
        case .fair: return model.t(.thermalFair)
        case .serious: return model.t(.thermalSerious)
        case .critical: return model.t(.thermalCritical)
        case .unknown: return model.t(.thermalUnknown)
        }
    }

    private func thermalColor(_ status: ThermalStatus) -> Color {
        switch status {
        case .nominal: return Palette.success
        case .fair: return Palette.warning
        case .serious, .critical: return Palette.danger
        case .unknown: return Palette.tertiary
        }
    }

    private func tempColor(_ celsius: Double) -> Color {
        if celsius >= 90 { return Palette.danger }
        if celsius >= 75 { return Palette.warning }
        return Palette.success
    }

    private func loadAverageDetail(_ values: [Double]) -> String {
        guard values.count >= 3 else { return "getloadavg" }
        return String(format: "5m %.2f · 15m %.2f", values[1], values[2])
    }

    private func uptime(_ seconds: TimeInterval) -> String {
        let totalMinutes = Int(seconds / 60)
        let days = totalMinutes / (24 * 60)
        let hours = (totalMinutes / 60) % 24
        let minutes = totalMinutes % 60
        if days > 0 { return "\(days)d \(hours)h \(minutes)m" }
        if hours > 0 { return "\(hours)h \(minutes)m" }
        return "\(minutes)m"
    }
}

private struct HardwareCard<Content: View>: View {
    let title: String
    let subtitle: String?
    private let content: Content

    init(title: String, subtitle: String?, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                    .font(Typography.title(12, weight: .semibold))
                    .foregroundColor(Palette.ink)
                Spacer(minLength: 4)
                if let subtitle {
                    Text(subtitle)
                        .font(Typography.mono(8.5))
                        .foregroundColor(Palette.tertiary)
                        .lineLimit(1)
                }
            }
            content
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Palette.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Palette.hairline, lineWidth: 0.6)
        )
    }
}

/// Stacked share bar for the CPU/GPU/ANE/DRAM/DCS power split.
private struct PowerBar: View {
    let segments: [(Color, Double)]

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: 1) {
                ForEach(segments.indices, id: \.self) { index in
                    Rectangle()
                        .fill(segments[index].0)
                        .frame(width: max(0, proxy.size.width * min(max(segments[index].1, 0), 1)))
                }
            }
        }
        .clipShape(Capsule())
        .background(Capsule().fill(Palette.hairline))
    }
}

private struct ThermalBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(Typography.caption(9, weight: .semibold))
            .foregroundColor(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(Capsule().fill(color.opacity(0.12)))
            .fixedSize()
    }
}

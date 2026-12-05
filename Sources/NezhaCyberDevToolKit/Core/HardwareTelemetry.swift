import Darwin
import Foundation
import IOKit

// MARK: - Public snapshot types

enum ThermalStatus: String, Sendable, Equatable {
    case nominal
    case fair
    case serious
    case critical
    case unknown
}

enum TemperatureGroup: String, Sendable, CaseIterable {
    case cpu
    case gpu
    case storage
    case battery
    case other

    var displayName: String {
        switch self {
        case .cpu: return "CPU / PMU"
        case .gpu: return "GPU / PMU2"
        case .storage: return "NAND"
        case .battery: return "Battery"
        case .other: return "Other"
        }
    }
}

struct TemperatureSensor: Identifiable, Sendable, Equatable {
    let id: String
    let name: String
    let group: TemperatureGroup
    let celsius: Double
}

struct FanSpeed: Identifiable, Sendable, Equatable {
    var id: Int { index }
    let index: Int
    let currentRPM: Double
    let minRPM: Double?
    let maxRPM: Double?
    let targetRPM: Double?
}

struct FanTelemetry: Sendable, Equatable {
    let available: Bool
    let fans: [FanSpeed]
    let reason: String?
}

struct BatteryTelemetry: Sendable, Equatable {
    let present: Bool
    let percentage: Int?
    let isCharging: Bool
    let isPluggedIn: Bool
    let timeRemainingMinutes: Int?
    let cycleCount: Int?
    let designCapacity: Int?
    let maxCapacity: Int?
    let healthPercent: Double?
    let temperatureCelsius: Double?
    let voltageVolts: Double?
    let amperageAmps: Double?
    let powerWatts: Double?
    let adapterName: String?
    let adapterWatts: Int?
    let condition: String?
}

struct GPUStats: Sendable, Equatable {
    let utilizationPercent: Double?
    let rendererUtilizationPercent: Double?
    let tilerUtilizationPercent: Double?
    let inUseMemoryBytes: Int64?
    let allocatedMemoryBytes: Int64?
}

struct MemoryStats: Sendable, Equatable {
    let totalBytes: Int64
    let usedBytes: Int64
    let compressedBytes: Int64
    let swapUsedBytes: Int64
    let swapTotalBytes: Int64
}

struct StorageStats: Sendable, Equatable {
    let totalBytes: Int64
    let freeBytes: Int64
}

struct CoreUsage: Identifiable, Sendable, Equatable {
    var id: Int { index }
    let index: Int
    let usage: Double
}

struct HardwareIdentity: Sendable, Equatable {
    let modelIdentifier: String
    let modelName: String
    let chip: String
    let physicalCores: Int
    let logicalCores: Int
    let performanceCores: Int?
    let efficiencyCores: Int?
    let memoryBytes: Int64
    let osVersion: String
    let osBuild: String
    let kernel: String
    let architecture: String
    let gpuName: String
    let gpuCores: Int?
    let displaySummary: String
}

struct HardwareSnapshot: Sendable, Equatable {
    let sampledAt: Date
    let identity: HardwareIdentity
    let uptime: TimeInterval
    let thermal: ThermalStatus
    let lowPowerMode: Bool
    let temperatures: [TemperatureSensor]
    let fans: FanTelemetry
    let battery: BatteryTelemetry
    let gpu: GPUStats?
    let cores: [CoreUsage]
    let loadAverage: [Double]
    let memory: MemoryStats
    let storage: StorageStats
    let power: PowerTelemetry?

    var cpuTemperature: Double? {
        temperatures.filter { $0.group == .cpu }.map(\.celsius).max()
    }

    var gpuTemperature: Double? {
        temperatures.filter { $0.group == .gpu }.map(\.celsius).max()
    }

    var ssdTemperature: Double? {
        temperatures.filter { $0.group == .storage }.map(\.celsius).max()
    }

    var batteryTemperature: Double? {
        temperatures.filter { $0.group == .battery }.map(\.celsius).max() ?? battery.temperatureCelsius
    }
}

// MARK: - HID temperature sensors

@_silgen_name("IOHIDEventSystemClientCreate")
private func IOHIDEventSystemClientCreate(_ allocator: CFAllocator?) -> CFTypeRef

@_silgen_name("IOHIDEventSystemClientCopyServices")
private func IOHIDEventSystemClientCopyServices(_ client: CFTypeRef) -> CFArray?

@_silgen_name("IOHIDServiceClientCopyProperty")
private func IOHIDServiceClientCopyProperty(_ service: CFTypeRef, _ key: CFString) -> CFTypeRef?

@_silgen_name("IOHIDServiceClientCopyEvent")
private func IOHIDServiceClientCopyEvent(
    _ service: CFTypeRef,
    _ type: Int64,
    _ options: Int32,
    _ timestamp: Int64
) -> CFTypeRef?

@_silgen_name("IOHIDEventGetFloatValue")
private func IOHIDEventGetFloatValue(_ event: CFTypeRef, _ field: Int32) -> Double

private enum HIDTemperature {
    static let temperatureEvent: Int64 = 15
    static let sensorUsagePage = 0xFF00
    static let temperatureUsage = 5

    static func read() -> [TemperatureSensor] {
        let client = IOHIDEventSystemClientCreate(kCFAllocatorDefault)
        guard let services = IOHIDEventSystemClientCopyServices(client) as? [CFTypeRef] else {
            return []
        }

        var seen = Set<String>()
        var sensors: [TemperatureSensor] = []
        for service in services {
            let page = IOHIDServiceClientCopyProperty(service, "PrimaryUsagePage" as CFString) as? Int
            let usage = IOHIDServiceClientCopyProperty(service, "PrimaryUsage" as CFString) as? Int
            guard page == sensorUsagePage, usage == temperatureUsage else { continue }
            guard let event = IOHIDServiceClientCopyEvent(service, temperatureEvent, 0, 0) else {
                continue
            }
            let celsius = IOHIDEventGetFloatValue(event, Int32(temperatureEvent << 16))
            guard celsius.isFinite, celsius > 0, celsius < 125 else { continue }
            let rawName = (IOHIDServiceClientCopyProperty(service, "Product" as CFString) as? String)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let name = (rawName?.isEmpty == false) ? rawName! : "temperature sensor"
            let key = String(format: "%.3f", celsius) + "|" + name
            guard seen.insert(key).inserted else { continue }
            sensors.append(TemperatureSensor(
                id: key,
                name: name,
                group: group(for: name),
                celsius: celsius
            ))
        }
        return sensors.sorted {
            if $0.group != $1.group { return $0.group.rawValue < $1.group.rawValue }
            return $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    private static func group(for name: String) -> TemperatureGroup {
        let lowered = name.lowercased()
        if lowered.contains("battery") || lowered.contains("gas gauge") { return .battery }
        if lowered.contains("nand") || lowered.contains("ssd") { return .storage }
        if lowered.contains("pmu2") { return .gpu }
        if lowered.contains("pmu") || lowered.contains("tdie") || lowered.contains("tdev") {
            return .cpu
        }
        return .other
    }
}

// MARK: - AppleSMC best effort

private enum SMCKeyType {
    static func string(_ value: UInt32) -> String {
        let bytes = [
            UInt8((value >> 24) & 0xFF), UInt8((value >> 16) & 0xFF),
            UInt8((value >> 8) & 0xFF), UInt8(value & 0xFF)
        ]
        return String(bytes: bytes, encoding: .ascii) ?? "????"
    }

    static func number(_ bytes: [UInt8], type: String) -> Double? {
        switch type {
        case "flt":
            guard bytes.count >= 4 else { return nil }
            let bits = UInt32(bytes[0]) << 24 | UInt32(bytes[1]) << 16
                | UInt32(bytes[2]) << 8 | UInt32(bytes[3])
            return Double(Float(bitPattern: bits))
        case "fpe2":
            guard bytes.count >= 2 else { return nil }
            return Double(UInt16(bytes[0]) << 8 | UInt16(bytes[1])) / 4.0
        case "sp78", "sp87", "sp5a", "sp69", "sp96":
            guard bytes.count >= 2 else { return nil }
            return Double(Int16(bitPattern: UInt16(bytes[0]) << 8 | UInt16(bytes[1]))) / 256.0
        case "ui8":
            return bytes.first.map(Double.init)
        case "ui16":
            guard bytes.count >= 2 else { return nil }
            return Double(UInt16(bytes[0]) << 8 | UInt16(bytes[1]))
        case "ui32":
            guard bytes.count >= 4 else { return nil }
            return Double(UInt32(bytes[0]) << 24 | UInt32(bytes[1]) << 16
                | UInt32(bytes[2]) << 8 | UInt32(bytes[3]))
        default:
            return nil
        }
    }
}

private struct SMCFourCC {
    static func value(_ key: String) -> UInt32 {
        key.utf8.reduce(0) { ($0 << 8) | UInt32($1) }
    }
}

private struct SMCVers {
    var major: UInt8 = 0
    var minor: UInt8 = 0
    var build: UInt8 = 0
    var reserved: UInt8 = 0
    var release: UInt16 = 0
}

private struct SMCPLimitData {
    var version: UInt16 = 0
    var length: UInt16 = 0
    var cpuPLimit: UInt32 = 0
    var gpuPLimit: UInt32 = 0
    var memPLimit: UInt32 = 0
}

private struct SMCKeyInfo {
    var dataSize: UInt32 = 0
    var dataType: UInt32 = 0
    var dataAttributes: UInt8 = 0
}

private struct SMCKeyData {
    var key: UInt32 = 0
    var vers = SMCVers()
    var pLimitData = SMCPLimitData()
    var keyInfo = SMCKeyInfo()
    var result: UInt8 = 0
    var status: UInt8 = 0
    var data8: UInt8 = 0
    var data32: UInt32 = 0
    var bytes: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
                UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
                UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
                UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8) =
        (0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
}

private final class SMCReader {
    private var connection: io_connect_t = 0
    private(set) var opened = false

    init?() {
        var service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC"))
        if service == 0 {
            service = IOServiceGetMatchingService(
                kIOMainPortDefault,
                IOServiceMatching("AppleSMCKeysEndpoint")
            )
        }
        guard service != 0 else { return nil }
        let result = IOServiceOpen(service, mach_task_self_, 0, &connection)
        IOObjectRelease(service)
        guard result == KERN_SUCCESS else { return nil }
        opened = true
    }

    deinit {
        if connection != 0 {
            IOServiceClose(connection)
        }
    }

    func info(for key: String) -> (size: UInt32, type: String, result: UInt8)? {
        var input = SMCKeyData()
        input.key = SMCFourCC.value(key)
        guard let output = call(&input, selector: 9) else { return nil }
        return (output.keyInfo.dataSize, SMCKeyType.string(output.keyInfo.dataType), output.result)
    }

    func read(_ key: String) -> (type: String, bytes: [UInt8])? {
        guard let info = info(for: key) else { return nil }
        var input = SMCKeyData()
        input.key = SMCFourCC.value(key)
        input.keyInfo.dataSize = info.size
        input.keyInfo.dataType = SMCFourCC.value(info.type)
        guard let output = call(&input, selector: 5) else { return nil }
        let bytes: [UInt8] = [
            output.bytes.0, output.bytes.1, output.bytes.2, output.bytes.3,
            output.bytes.4, output.bytes.5, output.bytes.6, output.bytes.7,
            output.bytes.8, output.bytes.9, output.bytes.10, output.bytes.11,
            output.bytes.12, output.bytes.13, output.bytes.14, output.bytes.15,
            output.bytes.16, output.bytes.17, output.bytes.18, output.bytes.19,
            output.bytes.20, output.bytes.21, output.bytes.22, output.bytes.23,
            output.bytes.24, output.bytes.25, output.bytes.26, output.bytes.27,
            output.bytes.28, output.bytes.29, output.bytes.30, output.bytes.31
        ]
        return (info.type, Array(bytes.prefix(Int(min(info.size, 32)))))
    }

    func number(_ key: String) -> Double? {
        guard let value = read(key) else { return nil }
        return SMCKeyType.number(value.bytes, type: value.type)
    }

    private func call(_ input: inout SMCKeyData, selector: UInt32) -> SMCKeyData? {
        var output = SMCKeyData()
        var outputSize = MemoryLayout<SMCKeyData>.stride
        let result = withUnsafePointer(to: &input) { pointer in
            pointer.withMemoryRebound(to: UInt8.self, capacity: MemoryLayout<SMCKeyData>.stride) {
                IOConnectCallStructMethod(
                    connection,
                    selector,
                    $0,
                    MemoryLayout<SMCKeyData>.stride,
                    &output,
                    &outputSize
                )
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        return output
    }
}

enum FanProbe {
    /// Raw SMC fan read. On Apple silicon the `AppleSMC` user client answers
    /// `kIOReturnNotPrivileged` (0xe00002c7) for key reads from a non-root
    /// process, so this only succeeds when the app itself runs as root.
    struct Reading: Codable, Sendable, Equatable {
        let index: Int
        let currentRPM: Double
        let minRPM: Double?
        let maxRPM: Double?
        let targetRPM: Double?
    }

    struct Report: Codable, Sendable, Equatable {
        let privileged: Bool
        let fans: [Reading]
        let error: String?
    }

    static func report() -> Report {
        guard let smc = SMCReader() else {
            return Report(privileged: false, fans: [], error: "AppleSMC service is unavailable.")
        }
        guard let countValue = smc.number("FNum"), countValue > 0 else {
            return Report(
                privileged: false,
                fans: [],
                error: "AppleSMC key reads need root on this macOS build; use the admin sample."
            )
        }

        let count = min(Int(countValue), 8)
        var fans: [Reading] = []
        for index in 0..<count {
            let prefix = "F\(index)"
            guard let current = smc.read(prefix + "Ac") else { continue }
            let currentRPM = SMCKeyType.number(current.bytes, type: current.type) ?? 0
            let minRPM = smc.read(prefix + "Mn").flatMap {
                SMCKeyType.number($0.bytes, type: $0.type)
            }
            let maxRPM = smc.read(prefix + "Mx").flatMap {
                SMCKeyType.number($0.bytes, type: $0.type)
            }
            let targetRPM = smc.read(prefix + "Tg").flatMap {
                SMCKeyType.number($0.bytes, type: $0.type)
            }
            fans.append(Reading(
                index: index,
                currentRPM: currentRPM,
                minRPM: minRPM,
                maxRPM: maxRPM,
                targetRPM: targetRPM
            ))
        }
        guard !fans.isEmpty else {
            return Report(privileged: false, fans: [], error: "FNum reported fans but F0Ac was unreadable.")
        }
        return Report(privileged: true, fans: fans, error: nil)
    }

    static func read() -> FanTelemetry {
        let report = report()
        guard report.privileged else {
            return FanTelemetry(
                available: false,
                fans: [],
                reason: report.error ?? "Fan RPM is unavailable."
            )
        }
        return FanTelemetry(available: true, fans: report.fans.map(Self.speed), reason: nil)
    }

    static func speed(_ reading: Reading) -> FanSpeed {
        FanSpeed(
            index: reading.index,
            currentRPM: reading.currentRPM,
            minRPM: reading.minRPM,
            maxRPM: reading.maxRPM,
            targetRPM: reading.targetRPM
        )
    }

    // MARK: - Administrator-assisted sample

    enum ProbeFailure: LocalizedError {
        case cancelled
        case refused(String)
        case undecodable(String)

        var errorDescription: String? {
            switch self {
            case .cancelled:
                return "The administrator request was cancelled."
            case .refused(let message), .undecodable(let message):
                return message
            }
        }
    }

    /// Re-runs the app binary as root through the standard macOS authorization
    /// prompt and parses the JSON fan report it prints. The helper only reads
    /// SMC keys; it never writes to the SMC and exits after one sample.
    static func adminRead(timeout: TimeInterval = 180) throws -> FanTelemetry {
        guard let executable = Bundle.main.executablePath else {
            throw ProbeFailure.refused("Cannot resolve the app executable path.")
        }
        let command = shellQuoted(executable) + " " + FanProbeCommand.flag
        let script = "do shell script \"\(appleScriptEscaped(command))\" with administrator privileges"
        let result = CommandRunner.run(
            executable: URL(fileURLWithPath: "/usr/bin/osascript"),
            arguments: ["-e", script],
            timeout: timeout
        )

        if result.timedOut {
            throw ProbeFailure.cancelled
        }
        guard result.succeeded else {
            let message = result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            if message.localizedCaseInsensitiveContains("cancel") || message.contains("-128") {
                throw ProbeFailure.cancelled
            }
            // `do shell script` turns a non-zero exit into an AppleScript error
            // that carries the helper's stderr, so a structured report can still
            // explain what went wrong.
            if let embedded = embeddedReport(in: message) {
                throw ProbeFailure.refused(embedded.error ?? "The privileged probe could not read fans.")
            }
            throw ProbeFailure.refused(message.isEmpty ? "osascript exited with \(result.status)" : message)
        }

        let output = result.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = output.data(using: .utf8),
              let report = try? JSONDecoder().decode(Report.self, from: data)
        else {
            throw ProbeFailure.undecodable(output.isEmpty ? "The privileged probe returned no data." : output)
        }
        guard report.privileged, !report.fans.isEmpty else {
            throw ProbeFailure.refused(report.error ?? "The privileged probe found no fans.")
        }
        return FanTelemetry(available: true, fans: report.fans.map(Self.speed), reason: nil)
    }

    private static func shellQuoted(_ value: String) -> String {
        "\"" + value.replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }

    /// Pulls the helper's JSON report out of an `osascript` failure message.
    private static func embeddedReport(in message: String) -> Report? {
        guard let start = message.firstIndex(of: "{"),
              let end = message.lastIndex(of: "}"),
              start < end
        else { return nil }
        let json = String(message[start...end])
        guard let data = json.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(Report.self, from: data)
    }

    private static func appleScriptEscaped(_ value: String) -> String {
        value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }
}

/// `--smc-fan-probe`: print one JSON fan report and exit.
///
/// The app re-invokes its own binary with this flag through `osascript … with
/// administrator privileges`, which is the only way to read `AppleSMC` fan
/// keys on current Apple silicon macOS builds.
enum FanProbeCommand {
    static let flag = "--smc-fan-probe"

    static var isRequested: Bool {
        CommandLine.arguments.contains(flag)
    }

    static func runAndExit() -> Never {
        let report = FanProbe.report()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        if let data = try? encoder.encode(report) {
            FileHandle.standardOutput.write(data)
            FileHandle.standardOutput.write(Data("\n".utf8))
        }
        exit(report.privileged ? 0 : 1)
    }
}

// MARK: - Hardware sampler

actor HardwareSampler {
    private var identity: HardwareIdentity?
    private var previousCoreSample: (totals: [UInt64], idles: [UInt64])?
    private lazy var powerReader: PowerReader? = PowerReader()

    func sample() -> HardwareSnapshot {
        if identity == nil {
            identity = Self.loadIdentity()
        }
        let currentIdentity = identity ?? Self.fallbackIdentity()
        let temperatures = HIDTemperature.read()
        let fans = FanProbe.read()
        let battery = Self.readBattery()
        let gpu = Self.readGPU()
        let cores = readCoreUsage()
        let memory = Self.readMemory()
        let power = powerReader?.sample()
        return HardwareSnapshot(
            sampledAt: Date(),
            identity: currentIdentity,
            uptime: ProcessInfo.processInfo.systemUptime,
            thermal: Self.thermalStatus(),
            lowPowerMode: ProcessInfo.processInfo.isLowPowerModeEnabled,
            temperatures: temperatures,
            fans: fans,
            battery: battery,
            gpu: gpu,
            cores: cores,
            loadAverage: Self.loadAverage(),
            memory: memory,
            storage: Self.storageUsage(),
            power: power
        )
    }

    private func readCoreUsage() -> [CoreUsage] {
        // The first sample has no previous tick snapshot to diff against, so
        // take a baseline and wait one short window instead of reporting 0%.
        if previousCoreSample == nil {
            previousCoreSample = coreTicks()
            usleep(250_000)
        }
        guard let current = coreTicks(), let baseline = previousCoreSample,
              baseline.totals.count == current.totals.count
        else { return [] }
        previousCoreSample = current

        return (0..<current.totals.count).map { index in
            let totalDelta = current.totals[index] >= baseline.totals[index]
                ? current.totals[index] - baseline.totals[index]
                : 0
            let idleDelta = current.idles[index] >= baseline.idles[index]
                ? current.idles[index] - baseline.idles[index]
                : 0
            let busy = totalDelta > 0 ? Double(totalDelta - min(totalDelta, idleDelta)) / Double(totalDelta) : 0
            return CoreUsage(index: index, usage: min(max(busy, 0), 1))
        }
    }

    /// Absolute tick counters per logical core, plus idle ticks.
    private func coreTicks() -> (totals: [UInt64], idles: [UInt64])? {
        var cpuInfo: processor_info_array_t?
        var infoCount: mach_msg_type_number_t = 0
        var cpuCount: natural_t = 0
        let result = host_processor_info(
            mach_host_self(),
            PROCESSOR_CPU_LOAD_INFO,
            &cpuCount,
            &cpuInfo,
            &infoCount
        )
        guard result == KERN_SUCCESS, let info = cpuInfo, cpuCount > 0 else { return nil }

        let loadInfo = info.withMemoryRebound(to: processor_cpu_load_info.self, capacity: Int(cpuCount)) {
            $0
        }
        var totals: [UInt64] = []
        var idles: [UInt64] = []
        for index in 0..<Int(cpuCount) {
            let ticks = loadInfo[index].cpu_ticks
            let user = UInt64(ticks.0)
            let system = UInt64(ticks.1)
            let idle = UInt64(ticks.2)
            let nice = UInt64(ticks.3)
            totals.append(user + system + idle + nice)
            idles.append(idle)
        }

        let size = vm_size_t(infoCount) * vm_size_t(MemoryLayout<integer_t>.stride)
        vm_deallocate(mach_task_self_, vm_address_t(bitPattern: info), size)
        return (totals, idles)
    }

    private static func loadIdentity() -> HardwareIdentity {
        let sysctl = SysctlReader()
        let model = sysctl.string("hw.model") ?? "Mac"
        let chip = sysctl.string("machdep.cpu.brand_string") ?? "Apple silicon"
        let physical = Int(sysctl.uint64("hw.physicalcpu") ?? 0)
        let logical = Int(sysctl.uint64("hw.logicalcpu") ?? 0)
        let performance = Int(sysctl.uint64("hw.perflevel0.logicalcpu") ?? 0)
        let efficiency = Int(sysctl.uint64("hw.perflevel1.logicalcpu") ?? 0)
        let memory = Int64(sysctl.uint64("hw.memsize") ?? 0)
        let version = ProcessInfo.processInfo.operatingSystemVersion
        let build = sysctl.string("kern.osversion") ?? "unknown"
        let kernel = unameString()
        let architecture = sysctl.string("hw.machine") ?? "unknown"

        var modelName = "Mac"
        var gpuName = chip
        var gpuCores: Int?
        var displaySummary = "—"
        let profile = CommandRunner.run(
            executable: URL(fileURLWithPath: "/usr/sbin/system_profiler"),
            arguments: ["-json", "SPHardwareDataType", "SPDisplaysDataType"],
            timeout: 8
        )
        if profile.succeeded,
           let data = profile.stdout.data(using: .utf8),
           let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let hardware = (root["SPHardwareDataType"] as? [[String: Any]])?.first {
                modelName = hardware["machine_name"] as? String ?? modelName
            }
            if let display = (root["SPDisplaysDataType"] as? [[String: Any]])?.first {
                gpuName = display["sppci_model"] as? String
                    ?? display["_name"] as? String
                    ?? gpuName
                gpuCores = Int(display["sppci_cores"] as? String ?? "")
                if let displays = display["spdisplays_ndrvs"] as? [[String: Any]],
                   let first = displays.first {
                    displaySummary = first["_spdisplays_resolution"] as? String
                        ?? first["spdisplays_pixelresolution"] as? String
                        ?? displaySummary
                }
            }
        }

        return HardwareIdentity(
            modelIdentifier: model,
            modelName: modelName,
            chip: chip,
            physicalCores: physical,
            logicalCores: logical,
            performanceCores: performance > 0 ? performance : nil,
            efficiencyCores: efficiency > 0 ? efficiency : nil,
            memoryBytes: memory,
            osVersion: "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)",
            osBuild: build,
            kernel: kernel,
            architecture: architecture,
            gpuName: gpuName,
            gpuCores: gpuCores,
            displaySummary: displaySummary
        )
    }

    private static func fallbackIdentity() -> HardwareIdentity {
        HardwareIdentity(
            modelIdentifier: "Mac",
            modelName: "Mac",
            chip: "unknown",
            physicalCores: 0,
            logicalCores: 0,
            performanceCores: nil,
            efficiencyCores: nil,
            memoryBytes: 0,
            osVersion: "unknown",
            osBuild: "unknown",
            kernel: "unknown",
            architecture: "unknown",
            gpuName: "unknown",
            gpuCores: nil,
            displaySummary: "—"
        )
    }

    private static func thermalStatus() -> ThermalStatus {
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: return .nominal
        case .fair: return .fair
        case .serious: return .serious
        case .critical: return .critical
        @unknown default: return .unknown
        }
    }

    private static func loadAverage() -> [Double] {
        var values = [Double](repeating: 0, count: 3)
        let count = getloadavg(&values, 3)
        return count > 0 ? Array(values.prefix(Int(count))) : []
    }

    private static func readMemory() -> MemoryStats {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size
        )
        let result = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        var pageSize: vm_size_t = 0
        host_page_size(mach_host_self(), &pageSize)
        let total = ProcessInfo.processInfo.physicalMemory
        guard result == KERN_SUCCESS else {
            return MemoryStats(
                totalBytes: Int64(total),
                usedBytes: 0,
                compressedBytes: 0,
                swapUsedBytes: 0,
                swapTotalBytes: 0
            )
        }
        let used = (Int64(stats.active_count) + Int64(stats.wire_count) + Int64(stats.compressor_page_count))
            * Int64(pageSize)
        let compressed = Int64(stats.compressor_page_count) * Int64(pageSize)
        let swap = SysctlReader().swapUsage()
        return MemoryStats(
            totalBytes: Int64(total),
            usedBytes: min(Int64(total), used),
            compressedBytes: compressed,
            swapUsedBytes: swap.used,
            swapTotalBytes: swap.total
        )
    }

    private static func storageUsage() -> StorageStats {
        var filesystem = statfs()
        guard statfs("/", &filesystem) == 0 else {
            return StorageStats(totalBytes: 0, freeBytes: 0)
        }
        let blockSize = Int64(filesystem.f_bsize)
        return StorageStats(
            totalBytes: Int64(filesystem.f_blocks) * blockSize,
            freeBytes: Int64(filesystem.f_bavail) * blockSize
        )
    }

    private static func readBattery() -> BatteryTelemetry {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != 0 else {
            return BatteryTelemetry(
                present: false,
                percentage: nil,
                isCharging: false,
                isPluggedIn: false,
                timeRemainingMinutes: nil,
                cycleCount: nil,
                designCapacity: nil,
                maxCapacity: nil,
                healthPercent: nil,
                temperatureCelsius: nil,
                voltageVolts: nil,
                amperageAmps: nil,
                powerWatts: nil,
                adapterName: nil,
                adapterWatts: nil,
                condition: nil
            )
        }
        defer { IOObjectRelease(service) }
        var properties: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &properties, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let dictionary = properties?.takeRetainedValue() as? [String: Any] else {
            return BatteryTelemetry(
                present: false,
                percentage: nil,
                isCharging: false,
                isPluggedIn: false,
                timeRemainingMinutes: nil,
                cycleCount: nil,
                designCapacity: nil,
                maxCapacity: nil,
                healthPercent: nil,
                temperatureCelsius: nil,
                voltageVolts: nil,
                amperageAmps: nil,
                powerWatts: nil,
                adapterName: nil,
                adapterWatts: nil,
                condition: nil
            )
        }

        let percentage = intValue(dictionary["CurrentCapacity"])
        let design = intValue(dictionary["DesignCapacity"])
        let maxCapacity = intValue(dictionary["AppleRawMaxCapacity"])
        let health: Double?
        if let design, design > 0, let maxCapacity {
            health = Double(maxCapacity) / Double(design) * 100
        } else {
            health = nil
        }
        let voltage = doubleValue(dictionary["Voltage"]).map { $0 / 1000 }
        let amperage = doubleValue(dictionary["InstantAmperage"])
            .map { $0 / 1000 }
            ?? doubleValue(dictionary["Amperage"]).map { $0 / 1000 }
        let power = voltage.flatMap { volts in amperage.map { abs(volts * $0) } }
        let temp = doubleValue(dictionary["Temperature"]).map { $0 / 100 }
        let adapter = dictionary["AdapterDetails"] as? [String: Any]
        let timeRemaining = intValue(dictionary["TimeRemaining"]).flatMap {
            $0 > 0 && $0 < 65_535 ? $0 : nil
        }
        let condition = intValue(dictionary["PermanentFailureStatus"]) == 0 ? "Good" : "Service"

        return BatteryTelemetry(
            present: percentage != nil,
            percentage: percentage,
            isCharging: boolValue(dictionary["IsCharging"]),
            isPluggedIn: boolValue(dictionary["ExternalConnected"]),
            timeRemainingMinutes: timeRemaining,
            cycleCount: intValue(dictionary["CycleCount"]),
            designCapacity: design,
            maxCapacity: maxCapacity,
            healthPercent: health,
            temperatureCelsius: temp,
            voltageVolts: voltage,
            amperageAmps: amperage,
            powerWatts: power,
            adapterName: adapter?["Name"] as? String,
            adapterWatts: intValue(adapter?["Watts"]),
            condition: condition
        )
    }

    private static func readGPU() -> GPUStats? {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(
            kIOMainPortDefault,
            IOServiceMatching("IOAccelerator"),
            &iterator
        ) == KERN_SUCCESS else { return nil }
        defer { IOObjectRelease(iterator) }

        var best: GPUStats?
        while case let service = IOIteratorNext(iterator), service != 0 {
            defer { IOObjectRelease(service) }
            var properties: Unmanaged<CFMutableDictionary>?
            guard IORegistryEntryCreateCFProperties(service, &properties, kCFAllocatorDefault, 0) == KERN_SUCCESS,
                  let dictionary = properties?.takeRetainedValue() as? [String: Any],
                  let stats = dictionary["PerformanceStatistics"] as? [String: Any] else {
                continue
            }
            let utilization = doubleValue(stats["Device Utilization %"])
            let renderer = doubleValue(stats["Renderer Utilization %"])
            let tiler = doubleValue(stats["Tiler Utilization %"])
            let inUse = int64Value(stats["In use system memory"])
            let allocated = int64Value(stats["Alloc system memory"])
            let candidate = GPUStats(
                utilizationPercent: utilization,
                rendererUtilizationPercent: renderer,
                tilerUtilizationPercent: tiler,
                inUseMemoryBytes: inUse,
                allocatedMemoryBytes: allocated
            )
            if best == nil || (utilization ?? 0) > (best?.utilizationPercent ?? -1) {
                best = candidate
            }
        }
        return best
    }

    private static func unameString() -> String {
        var info = utsname()
        uname(&info)
        let release = withUnsafePointer(to: &info.release) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) {
                String(cString: $0)
            }
        }
        return "Darwin \(release)"
    }
}

// MARK: - Small system helpers

private struct SysctlReader {
    func string(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return nil }
        return String(cString: buffer)
    }

    func uint64(_ name: String) -> UInt64? {
        var value: UInt64 = 0
        var size = MemoryLayout<UInt64>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0 else { return nil }
        return value
    }

    func swapUsage() -> (used: Int64, total: Int64) {
        var usage = xsw_usage()
        var size = MemoryLayout<xsw_usage>.size
        guard sysctlbyname("vm.swapusage", &usage, &size, nil, 0) == 0 else {
            return (0, 0)
        }
        return (Int64(usage.xsu_used), Int64(usage.xsu_total))
    }
}

private func intValue(_ value: Any?) -> Int? {
    if let number = value as? NSNumber { return number.intValue }
    if let int = value as? Int { return int }
    if let string = value as? String { return Int(string) }
    return nil
}

private func doubleValue(_ value: Any?) -> Double? {
    if let number = value as? NSNumber { return number.doubleValue }
    if let double = value as? Double { return double }
    if let string = value as? String { return Double(string) }
    return nil
}

private func int64Value(_ value: Any?) -> Int64? {
    if let number = value as? NSNumber { return number.int64Value }
    if let int = value as? Int64 { return int }
    return nil
}

private func boolValue(_ value: Any?) -> Bool {
    if let number = value as? NSNumber { return number.boolValue }
    if let bool = value as? Bool { return bool }
    return false
}

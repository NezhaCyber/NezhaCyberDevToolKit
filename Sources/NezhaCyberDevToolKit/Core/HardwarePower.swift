import Darwin
import Foundation

// MARK: - SoC power through IOReport

/// Instantaneous chip power in watts, derived from the IOReport "Energy Model"
/// counters in `/usr/lib/libIOReport.dylib`.
///
/// The counters are cumulative energy deltas, so a reading is the difference
/// between two samples divided by the elapsed wall-clock window. Units come
/// from each channel's `IOReportChannelUnit` label (`mJ` or `nJ`), matching what
/// `powermetrics` reports, but the whole path is read from userspace: no
/// administrator prompt and no sampling daemon.
struct PowerTelemetry: Sendable, Equatable {
    let cpuWatts: Double
    let gpuWatts: Double
    let aneWatts: Double
    let dramWatts: Double
    let dcsWatts: Double
    /// CPU + GPU + ANE + DRAM + display controller, the figure `powermetrics`
    /// calls the package/SoC total.
    let totalWatts: Double
    /// Seconds covered by the delta window.
    let window: TimeInterval
}

/// Best-effort reader for the private IOReport API.
///
/// `IOReport` is not a public framework, so nothing is linked at build time:
/// the dylib is opened lazily and every symbol is resolved with `dlsym`. Any
/// missing symbol or unexpected layout makes `init` fail, which the UI renders
/// as "unavailable" instead of crashing.
final class PowerReader {
    private typealias CopyChannelsFn = @convention(c) (
        CFString, CFString?, UInt64, UInt64, UInt64
    ) -> Unmanaged<CFMutableDictionary>?
    private typealias CreateSubscriptionFn = @convention(c) (
        UnsafeMutableRawPointer?, CFMutableDictionary, UnsafeMutablePointer<CFMutableDictionary?>?, UInt64, CFTypeRef?
    ) -> Unmanaged<CFTypeRef>?
    private typealias CreateSamplesFn = @convention(c) (
        CFTypeRef?, CFMutableDictionary, CFTypeRef?
    ) -> Unmanaged<CFDictionary>?
    private typealias CreateDeltaFn = @convention(c) (
        CFDictionary, CFDictionary, CFTypeRef?
    ) -> Unmanaged<CFDictionary>?
    private typealias ChannelNameFn = @convention(c) (CFDictionary) -> Unmanaged<CFString>?
    private typealias ChannelUnitFn = @convention(c) (CFDictionary) -> Unmanaged<CFString>?
    private typealias ChannelValueFn = @convention(c) (CFDictionary, Int32) -> Int64

    private enum API {
        static let handle: UnsafeMutableRawPointer? = dlopen("/usr/lib/libIOReport.dylib", RTLD_NOW)

        static let copyChannels = symbol("IOReportCopyChannelsInGroup", as: CopyChannelsFn.self)
        static let createSubscription = symbol("IOReportCreateSubscription", as: CreateSubscriptionFn.self)
        static let createSamples = symbol("IOReportCreateSamples", as: CreateSamplesFn.self)
        static let createDelta = symbol("IOReportCreateSamplesDelta", as: CreateDeltaFn.self)
        static let channelName = symbol("IOReportChannelGetChannelName", as: ChannelNameFn.self)
        static let channelUnit = symbol("IOReportChannelGetUnitLabel", as: ChannelUnitFn.self)
        static let channelValue = symbol("IOReportSimpleGetIntegerValue", as: ChannelValueFn.self)

        static var isAvailable: Bool {
            copyChannels != nil && createSubscription != nil && createSamples != nil
                && createDelta != nil && channelName != nil && channelUnit != nil && channelValue != nil
        }

        private static func symbol<T>(_ name: String, as type: T.Type) -> T? {
            guard let handle, let pointer = dlsym(handle, name) else { return nil }
            return unsafeBitCast(pointer, to: T.self)
        }
    }

    private var subscription: CFTypeRef?
    private var channels: CFMutableDictionary?
    private var previous: CFDictionary?
    private var previousDate: Date?

    init?() {
        guard API.isAvailable,
              let copyChannels = API.copyChannels,
              let createSubscription = API.createSubscription,
              let desired = copyChannels("Energy Model" as CFString, nil, 0, 0, 0)?.takeRetainedValue()
        else { return nil }

        var subscribed: CFMutableDictionary?
        guard let created = createSubscription(nil, desired, &subscribed, 0, nil)?.takeRetainedValue(),
              let subscribed
        else { return nil }

        subscription = created
        channels = subscribed
    }

    /// Reads one delta window. The first call seeds the baseline and waits a
    /// short window so the very first snapshot already carries watts.
    func sample() -> PowerTelemetry? {
        guard API.isAvailable else { return nil }
        if previous == nil {
            guard let baseline = takeSample() else { return nil }
            previous = baseline
            previousDate = Date()
            usleep(250_000)
        }
        guard let current = takeSample() else { return nil }
        let now = Date()
        defer {
            previous = current
            previousDate = now
        }
        guard let baseline = previous, let baselineDate = previousDate,
              let createDelta = API.createDelta,
              let delta = createDelta(baseline, current, nil)?.takeRetainedValue()
        else { return nil }

        let window = now.timeIntervalSince(baselineDate)
        guard window >= 0.2 else { return nil }
        return Self.telemetry(from: delta, window: window)
    }

    private func takeSample() -> CFDictionary? {
        guard let subscription, let channels, let createSamples = API.createSamples else { return nil }
        return createSamples(subscription, channels, nil)?.takeRetainedValue()
    }

    private static func telemetry(from delta: CFDictionary, window: TimeInterval) -> PowerTelemetry? {
        guard let channels = (delta as NSDictionary)["IOReportChannels"] as? [Any] else { return nil }
        var watts: [String: Double] = [:]
        for item in channels {
            let channel = item as! CFDictionary
            guard let name = string(API.channelName, channel),
                  let unit = string(API.channelUnit, channel),
                  let factor = energyScale(unit),
                  let value = API.channelValue?(channel, 0)
            else { continue }
            // Keep the largest of duplicate names so `GPU Energy`/`GPU` and
            // `CPU Energy`/`PCPU` do not double count in the total.
            let reading = Double(value) / factor / window
            if reading > (watts[name] ?? -1) {
                watts[name] = max(reading, 0)
            }
        }

        let cpu = watts["CPU Energy"] ?? ((watts["PCPU"] ?? 0) + (watts["ECPU"] ?? 0))
        let gpu = watts["GPU Energy"] ?? watts["GPU"] ?? 0
        let ane = watts["ANE"] ?? 0
        let dram = watts["DRAM"] ?? 0
        let dcs = watts["DCS"] ?? 0
        guard cpu > 0 || gpu > 0 || ane > 0 || dram > 0 else { return nil }

        return PowerTelemetry(
            cpuWatts: cpu,
            gpuWatts: gpu,
            aneWatts: ane,
            dramWatts: dram,
            dcsWatts: dcs,
            totalWatts: cpu + gpu + ane + dram + dcs,
            window: window
        )
    }

    private static func string(
        _ function: (@convention(c) (CFDictionary) -> Unmanaged<CFString>?)?,
        _ channel: CFDictionary
    ) -> String? {
        // `IOReportChannelGet*` follow the CoreFoundation "Get" rule: +0.
        guard let function, let value = function(channel)?.takeUnretainedValue() else { return nil }
        let text = (value as String).trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    /// `IOReportChannelUnit` is a four-character code: `mJ`, `uJ` or `nJ`.
    private static func energyScale(_ unit: String) -> Double? {
        switch unit {
        case "J": return 1
        case "mJ": return 1_000
        case "uJ": return 1_000_000
        case "nJ": return 1_000_000_000
        default: return nil
        }
    }
}

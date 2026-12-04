import Foundation

enum ByteFormat {
    private static let units = ["B", "KB", "MB", "GB", "TB", "PB"]

    static func precise(_ bytes: Int64) -> String {
        format(bytes, preferredDecimals: nil)
    }

    static func compact(_ bytes: Int64) -> String {
        if bytes <= 0 { return "0 B" }
        let value = Double(bytes)
        if value >= 1_000_000_000 {
            return String(format: "%.1f GB", value / 1_000_000_000)
        }
        if value >= 1_000_000 {
            return String(format: "%.0f MB", value / 1_000_000)
        }
        if value >= 1_000 {
            return String(format: "%.0f KB", value / 1_000)
        }
        return "\(bytes) B"
    }

    private static func format(_ bytes: Int64, preferredDecimals: Int?) -> String {
        guard bytes > 0 else { return "0 B" }
        var value = Double(bytes)
        var index = 0
        while value >= 1000 && index < units.count - 1 {
            value /= 1000
            index += 1
        }
        let decimals: Int
        if let preferredDecimals {
            decimals = preferredDecimals
        } else if index >= 3 {
            decimals = value < 10 ? 2 : (value < 100 ? 1 : 0)
        } else {
            decimals = 0
        }
        return String(format: "%.\(decimals)f %@", value, units[index])
    }
}

enum RelativeTime {
    static func string(since date: Date, language: ResolvedLanguage, now: Date = Date()) -> String {
        if now.timeIntervalSince(date) < 60 {
            return language == .zh ? "刚刚" : "just now"
        }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = language.locale
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: now)
    }
}

enum ProcessHabit: String, CaseIterable, Sendable {
    case xcode
    case androidStudio
    case gradle
    case docker
    case flutter

    var labelKey: TextKey {
        switch self {
        case .xcode: return .runXcode
        case .androidStudio: return .runAndroidStudio
        case .gradle: return .runGradle
        case .docker: return .runDocker
        case .flutter: return .runFlutter
        }
    }

    func applies(to ecosystem: Ecosystem) -> Bool {
        switch self {
        case .xcode: return ecosystem == .xcode
        case .androidStudio, .gradle: return ecosystem == .android
        case .docker: return ecosystem == .docker
        case .flutter: return ecosystem == .flutter
        }
    }
}

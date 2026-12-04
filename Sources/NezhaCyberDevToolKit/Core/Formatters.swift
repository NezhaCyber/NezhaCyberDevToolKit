import Foundation

enum ByteFormat {
    private static let units = ["B", "KB", "MB", "GB", "TB", "PB"]

    static func precise(_ bytes: Int64) -> String {
        format(bytes, preferredDecimals: nil)
    }

    /// Exact byte count with locale grouping; decimal units are used elsewhere.
    static func exact(_ bytes: Int64) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = .current
        formatter.maximumFractionDigits = 0
        let number = formatter.string(from: NSNumber(value: bytes)) ?? "\(bytes)"
        return "\(number) B"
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

enum DateText {
    static func exact(_ date: Date, language: ResolvedLanguage) -> String {
        let formatter = DateFormatter()
        formatter.locale = language.locale
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

enum RelativeTime {
    static func string(since date: Date, language: ResolvedLanguage, now: Date = Date()) -> String {
        let seconds = max(0, now.timeIntervalSince(date))
        if seconds < 60 {
            return language == .zh ? "刚刚" : "just now"
        }
        let minutes = Int(seconds / 60)
        if minutes < 60 {
            return language == .zh ? "\(minutes) 分钟前" : "\(minutes) min ago"
        }
        let hours = minutes / 60
        if hours < 24 {
            return language == .zh ? "\(hours) 小时前" : "\(hours) hr ago"
        }
        let days = hours / 24
        if days < 7 {
            return language == .zh ? "\(days) 天前" : "\(days) d ago"
        }
        let weeks = days / 7
        if weeks < 5 {
            return language == .zh ? "\(weeks) 周前" : "\(weeks) w ago"
        }
        let months = days / 30
        if months < 12 {
            return language == .zh ? "\(months) 个月前" : "\(months) mo ago"
        }
        let years = days / 365
        return language == .zh ? "\(years) 年前" : "\(years) y ago"
    }
}

enum ProcessHabit: String, CaseIterable, Sendable {
    case xcode
    case androidStudio
    case gradle
    case docker
    case flutter
    case aiRuntime

    var labelKey: TextKey {
        switch self {
        case .xcode: return .runXcode
        case .androidStudio: return .runAndroidStudio
        case .gradle: return .runGradle
        case .docker: return .runDocker
        case .flutter: return .runFlutter
        case .aiRuntime: return .runAI
        }
    }

    func applies(to ecosystem: Ecosystem) -> Bool {
        switch self {
        case .xcode: return ecosystem == .xcode
        case .androidStudio, .gradle: return ecosystem == .android
        case .docker: return ecosystem == .docker
        case .flutter: return ecosystem == .flutter
        case .aiRuntime: return ecosystem == .ai
        }
    }
}

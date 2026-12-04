import Foundation

struct AppConfig: Codable, Equatable, Sendable {
    var workspaceRoots: [String]
    var exclusions: [String]
    var deletionMethod: CleanMethod
    var autoCleanSafeCaches: Bool
    var strictProcessGuard: Bool
    var language: AppLanguage
    var rescanOnOpen: Bool
    var pinPopover: Bool
    var showSizeInMenuBar: Bool
    var monitorInterval: MonitorInterval

    static let defaults = AppConfig(
        workspaceRoots: ["~/Projects", "~/Developer", "~/Code", "~/Desktop"],
        exclusions: [],
        deletionMethod: .trash,
        autoCleanSafeCaches: false,
        strictProcessGuard: false,
        language: .system,
        rescanOnOpen: true,
        pinPopover: false,
        showSizeInMenuBar: true,
        monitorInterval: .realtime
    )

    func resolvedWorkspaceRoots(home: URL) -> [URL] {
        var seen = Set<String>()
        return workspaceRoots.compactMap { raw in
            let url = PathTools.expand(raw, home: home)
            guard PathTools.isDirectory(url) else { return nil }
            let key = url.path.lowercased()
            guard seen.insert(key).inserted else { return nil }
            return url
        }
    }

    func resolvedExclusions(home: URL) -> [URL] {
        exclusions.map { PathTools.expand($0, home: home) }
    }
}

struct ConfigStore {
    let paths: AppPaths

    func load() -> AppConfig {
        guard let text = try? String(contentsOf: paths.configFile, encoding: .utf8) else {
            return .defaults
        }
        return TOML.decodeConfig(text) ?? .defaults
    }

    @discardableResult
    func save(_ config: AppConfig) -> Bool {
        do {
            try paths.prepare()
            let text = TOML.encodeConfig(config)
            try text.write(to: paths.configFile, atomically: true, encoding: .utf8)
            return true
        } catch {
            return false
        }
    }
}

/// Minimal TOML writer/reader for the fixed config schema.
/// The file stays human-editable, but the app never depends on a TOML runtime.
enum TOML {
    static func encodeConfig(_ config: AppConfig) -> String {
        var lines: [String] = []
        lines.append("# NezhaCyberDevToolKit configuration")
        lines.append("# Paths may use ~. Edit while the app is stopped, or use Settings.")
        lines.append("")
        lines.append("workspace_roots = " + encodeArray(config.workspaceRoots))
        lines.append("exclusions = " + encodeArray(config.exclusions))
        lines.append("deletion_method = \"\(config.deletionMethod.rawValue)\"")
        lines.append("auto_clean_safe_caches = \(config.autoCleanSafeCaches)")
        lines.append("strict_process_guard = \(config.strictProcessGuard)")
        lines.append("language = \"\(config.language.rawValue)\"")
        lines.append("rescan_on_open = \(config.rescanOnOpen)")
        lines.append("pin_popover = \(config.pinPopover)")
        lines.append("show_size_in_menu_bar = \(config.showSizeInMenuBar)")
        lines.append("monitor_interval = \"\(config.monitorInterval.rawValue)\"")
        lines.append("")
        return lines.joined(separator: "\n")
    }

    static func decodeConfig(_ text: String) -> AppConfig? {
        var values: [String: String] = [:]
        for rawLine in text.components(separatedBy: .newlines) {
            let line = stripComment(rawLine).trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty, let equals = firstUnquotedEquals(in: line) else { continue }
            let key = line[..<equals].trimmingCharacters(in: .whitespaces)
            let value = line[line.index(after: equals)...].trimmingCharacters(in: .whitespaces)
            values[key] = value
        }

        var config = AppConfig.defaults
        if let raw = values["workspace_roots"], let list = decodeArray(raw) {
            config.workspaceRoots = list
        }
        if let raw = values["exclusions"], let list = decodeArray(raw) {
            config.exclusions = list
        }
        if let raw = values["deletion_method"], let method = CleanMethod(rawValue: unquote(raw)) {
            config.deletionMethod = method
        }
        if let raw = values["auto_clean_safe_caches"], let flag = decodeBool(raw) {
            config.autoCleanSafeCaches = flag
        }
        if let raw = values["strict_process_guard"], let flag = decodeBool(raw) {
            config.strictProcessGuard = flag
        }
        if let raw = values["language"], let language = AppLanguage(rawValue: unquote(raw)) {
            config.language = language
        }
        if let raw = values["rescan_on_open"], let flag = decodeBool(raw) {
            config.rescanOnOpen = flag
        }
        if let raw = values["pin_popover"], let flag = decodeBool(raw) {
            config.pinPopover = flag
        }
        if let raw = values["show_size_in_menu_bar"], let flag = decodeBool(raw) {
            config.showSizeInMenuBar = flag
        }
        if let raw = values["monitor_interval"],
           let interval = MonitorInterval(rawValue: unquote(raw)) {
            config.monitorInterval = interval
        }
        return config
    }

    private static func encodeArray(_ values: [String]) -> String {
        let encoded = values.map { value in
            "\"" + value
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\"", with: "\\\"") + "\""
        }
        return "[" + encoded.joined(separator: ", ") + "]"
    }

    private static func decodeArray(_ raw: String) -> [String]? {
        let trimmed = raw.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasPrefix("["), trimmed.hasSuffix("]") else { return nil }
        let body = trimmed.dropFirst().dropLast()
        var values: [String] = []
        var current = ""
        var inString = false
        var escaped = false

        for character in body {
            if escaped {
                current.append(character)
                escaped = false
                continue
            }
            if character == "\\" && inString {
                escaped = true
                continue
            }
            if character == "\"" {
                inString.toggle()
                continue
            }
            if character == "," && !inString {
                let value = current.trimmingCharacters(in: .whitespaces)
                if !value.isEmpty { values.append(value) }
                current = ""
                continue
            }
            if inString {
                current.append(character)
            }
        }
        let tail = current.trimmingCharacters(in: .whitespaces)
        if !tail.isEmpty { values.append(tail) }
        return values
    }

    private static func decodeBool(_ raw: String) -> Bool? {
        switch unquote(raw).lowercased() {
        case "true", "yes", "1": return true
        case "false", "no", "0": return false
        default: return nil
        }
    }

    private static func unquote(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespaces)
        guard trimmed.count >= 2, trimmed.hasPrefix("\""), trimmed.hasSuffix("\"") else {
            return trimmed
        }
        return String(trimmed.dropFirst().dropLast())
            .replacingOccurrences(of: "\\\"", with: "\"")
            .replacingOccurrences(of: "\\\\", with: "\\")
    }

    private static func stripComment(_ line: String) -> String {
        var inString = false
        var previous: Character = " "
        for (index, character) in line.enumerated() {
            if character == "\"" && previous != "\\" {
                inString.toggle()
            }
            if character == "#" && !inString {
                return String(line.prefix(index))
            }
            previous = character
        }
        return line
    }

    private static func firstUnquotedEquals(in line: String) -> String.Index? {
        var inString = false
        var previous: Character = " "
        for index in line.indices {
            let character = line[index]
            if character == "\"" && previous != "\\" {
                inString.toggle()
            }
            if character == "=" && !inString {
                return index
            }
            previous = character
        }
        return nil
    }
}

import Foundation

struct AppPaths {
    let home: URL

    static let toolFolder = "nezha-dev-toolkit"

    init(home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.home = home.standardizedFileURL
    }

    static var live: AppPaths { AppPaths() }

    var configDirectory: URL {
        home.appendingPathComponent(".config", isDirectory: true)
            .appendingPathComponent(Self.toolFolder, isDirectory: true)
    }

    var configFile: URL {
        configDirectory.appendingPathComponent("config.toml")
    }

    var stateDirectory: URL {
        home.appendingPathComponent(".local", isDirectory: true)
            .appendingPathComponent("share", isDirectory: true)
            .appendingPathComponent(Self.toolFolder, isDirectory: true)
    }

    var auditLogFile: URL {
        stateDirectory.appendingPathComponent("cleanup.log")
    }

    var rotatedAuditLogFile: URL {
        stateDirectory.appendingPathComponent("cleanup.log.1")
    }

    func prepare() throws {
        let fm = FileManager.default
        try fm.createDirectory(at: configDirectory, withIntermediateDirectories: true)
        try fm.createDirectory(at: stateDirectory, withIntermediateDirectories: true)
    }
}

enum PathTools {
    static func expand(_ path: String, home: URL) -> URL {
        let expanded: String
        if path == "~" {
            expanded = home.path
        } else if path.hasPrefix("~/") {
            expanded = home.path + String(path.dropFirst())
        } else {
            expanded = path
        }
        return URL(fileURLWithPath: expanded).standardizedFileURL
    }

    static func contract(_ url: URL, home: URL) -> String {
        let path = url.standardizedFileURL.path
        let homePath = home.standardizedFileURL.path
        if path == homePath { return "~" }
        if path.hasPrefix(homePath + "/") {
            return "~" + String(path.dropFirst(homePath.count))
        }
        return path
    }

    static func isDirectory(_ url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) && isDirectory.boolValue
    }

    static func exists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path)
    }

    static func abbreviated(_ path: String, components: Int = 3) -> String {
        let parts = path.split(separator: "/").map(String.init)
        guard parts.count > components else { return path }
        return ".../" + parts.suffix(components).joined(separator: "/")
    }
}

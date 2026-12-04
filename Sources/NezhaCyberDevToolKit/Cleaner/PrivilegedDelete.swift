import Foundation

/// Deletes administrator-owned system caches through the native macOS
/// authorization prompt. The shell command is static; the path is passed to
/// AppleScript `quoted form`, so no path text is interpreted as shell syntax.
enum PrivilegedDelete {
    static func script(for path: String) throws -> String {
        guard !path.isEmpty,
              path.unicodeScalars.allSatisfy({ $0.value >= 0x20 }) else {
            throw CleanRefusal.commandFailed("Path contains control characters")
        }
        let escaped = path
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        return "do shell script \"/bin/rm -rf \" & quoted form of \"\(escaped)\" with administrator privileges"
    }

    static func remove(path: String) throws {
        let script = try script(for: path)
        let result = CommandRunner.run(
            executable: URL(fileURLWithPath: "/usr/bin/osascript"),
            arguments: ["-e", script],
            timeout: 180
        )

        if result.timedOut {
            throw CleanRefusal.authorizationCancelled
        }
        guard result.succeeded else {
            let message = result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            if message.localizedCaseInsensitiveContains("cancel") || message.contains("-128") {
                throw CleanRefusal.authorizationCancelled
            }
            throw CleanRefusal.authorizationFailed(message.isEmpty ? "osascript exited with \(result.status)" : message)
        }
        if PathTools.exists(URL(fileURLWithPath: path)) {
            throw CleanRefusal.commandFailed("Administrator deletion did not remove \(path)")
        }
    }
}

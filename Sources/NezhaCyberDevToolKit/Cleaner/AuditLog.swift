import Foundation

final class AuditLog: @unchecked Sendable {
    let fileURL: URL
    let rotatedURL: URL
    private let limit: Int64
    private let lock = NSLock()

    init(paths: AppPaths, limit: Int64 = 1_048_576) {
        self.fileURL = paths.auditLogFile
        self.rotatedURL = paths.rotatedAuditLogFile
        self.limit = limit
    }

    func touch() {
        lock.lock()
        defer { lock.unlock() }
        ensureParentDirectory()
        if !FileManager.default.fileExists(atPath: fileURL.path) {
            FileManager.default.createFile(atPath: fileURL.path, contents: nil)
        }
    }

    func record(
        action: String,
        path: String,
        bytes: Int64,
        method: CleanMethod,
        outcome: String,
        note: String = ""
    ) {
        lock.lock()
        defer { lock.unlock() }

        ensureParentDirectory()
        rotateIfNeeded()

        let timestamp = ISO8601DateFormatter.local.string(from: Date())
        let escapedPath = path.replacingOccurrences(of: "\t", with: " ").replacingOccurrences(of: "\n", with: " ")
        let escapedNote = note.replacingOccurrences(of: "\t", with: " ").replacingOccurrences(of: "\n", with: " ")
        let line = "\(timestamp)\t\(method.rawValue)\t\(action)\t\(outcome)\t\(bytes)\t\(escapedPath)\t\(escapedNote)\n"

        guard let data = line.data(using: .utf8) else { return }
        if let handle = try? FileHandle(forWritingTo: fileURL) {
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
        } else {
            FileManager.default.createFile(atPath: fileURL.path, contents: data)
        }
    }

    private func ensureParentDirectory() {
        try? FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
    }

    private func rotateIfNeeded() {
        let attributes = try? FileManager.default.attributesOfItem(atPath: fileURL.path)
        let size = (attributes?[.size] as? NSNumber)?.int64Value ?? 0
        guard size >= limit else { return }

        let manager = FileManager.default
        if manager.fileExists(atPath: rotatedURL.path) {
            try? manager.removeItem(at: rotatedURL)
        }
        try? manager.moveItem(at: fileURL, to: rotatedURL)
        manager.createFile(atPath: fileURL.path, contents: nil)
    }
}

private extension ISO8601DateFormatter {
    static let local: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        formatter.timeZone = .current
        return formatter
    }()
}

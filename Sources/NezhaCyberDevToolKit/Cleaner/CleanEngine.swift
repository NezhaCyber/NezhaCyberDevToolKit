import Foundation

final class CleanEngine: @unchecked Sendable {
    typealias PrivilegedRemoval = (String) throws -> Void

    private let policy: PathGuard
    private let audit: AuditLog
    private let dockerExecutable: URL?
    private let privilegedRemoval: PrivilegedRemoval

    init(
        paths: AppPaths,
        workspaceRoots: [URL],
        toolchain: ToolchainPaths? = nil,
        systemRoots: [URL] = CacheCatalog.systemRoots,
        privilegedRemoval: PrivilegedRemoval? = nil
    ) {
        let resolved = toolchain ?? ToolchainPaths.resolve(
            home: paths.home,
            searchPaths: ShellEnvironment.searchPaths(home: paths.home)
        )
        self.policy = PathGuard(
            home: paths.home,
            workspaceRoots: workspaceRoots,
            toolchain: resolved,
            systemRoots: systemRoots
        )
        self.audit = AuditLog(paths: paths)
        self.dockerExecutable = resolved.dockerExecutable
        self.privilegedRemoval = privilegedRemoval ?? { try PrivilegedDelete.remove(path: $0) }
    }

    func clean(target: ScanTarget, method: CleanMethod) throws -> CleanReceipt {
        switch target.action {
        case .delete:
            if target.requiresAdmin {
                return try cleanPrivileged(target)
            }
            return try cleanPath(target, method: method)
        case .dockerBuilderPrune, .dockerImagePrune, .dockerContainerPrune, .dockerUnusedImages:
            return try pruneDocker(target)
        case .inspect:
            throw CleanRefusal.readOnlyTarget(target.path)
        }
    }

    func sweep(apks: [ApkFile], method: CleanMethod) -> SweepResult {
        var removed: [ApkFile] = []
        var failures: [String] = []
        var bytes: Int64 = 0

        for apk in apks {
            do {
                let url = try policy.validateAPK(path: apk.path)
                let measured = BlockSizer.measure(url).bytes
                let freed = measured > 0 ? measured : apk.bytes
                // Re-check after sizing so a replaced path cannot slip through.
                let confirmed = try policy.validateAPK(path: url.path)
                try remove(confirmed, method: method)
                audit.record(
                    action: "apk",
                    path: url.path,
                    bytes: freed,
                    method: method,
                    outcome: "ok",
                    note: "project=\(apk.project)"
                )
                removed.append(apk)
                bytes += freed
            } catch {
                audit.record(
                    action: "apk",
                    path: apk.path,
                    bytes: apk.bytes,
                    method: method,
                    outcome: "failed",
                    note: error.localizedDescription
                )
                failures.append(apk.path)
            }
        }

        return SweepResult(removed: removed, failures: failures, bytes: bytes, timestamp: Date())
    }

    private func cleanPath(_ target: ScanTarget, method: CleanMethod) throws -> CleanReceipt {
        let url: URL
        do {
            url = try policy.validateDeletion(path: target.path)
        } catch {
            audit.record(
                action: "target",
                path: target.path,
                bytes: target.bytes,
                method: method,
                outcome: "refused",
                note: error.localizedDescription
            )
            throw error
        }

        let measured = BlockSizer.measure(url).bytes
        let bytes = measured > 0 ? measured : target.bytes

        // Re-check after sizing so a replaced path cannot slip through.
        let confirmed: URL
        do {
            confirmed = try policy.validateDeletion(path: url.path)
        } catch {
            audit.record(
                action: "target",
                path: url.path,
                bytes: bytes,
                method: method,
                outcome: "refused",
                note: error.localizedDescription
            )
            throw error
        }

        do {
            try remove(confirmed, method: method)
        } catch {
            audit.record(
                action: "target",
                path: url.path,
                bytes: bytes,
                method: method,
                outcome: "failed",
                note: error.localizedDescription
            )
            throw CleanRefusal.commandFailed(error.localizedDescription)
        }

        audit.record(
            action: "target",
            path: confirmed.path,
            bytes: bytes,
            method: method,
            outcome: "ok",
            note: target.title
        )

        return CleanReceipt(
            path: confirmed.path,
            bytes: bytes,
            method: method,
            removedCount: 1,
            note: nil,
            timestamp: Date()
        )
    }

    private func cleanPrivileged(_ target: ScanTarget) throws -> CleanReceipt {
        let url: URL
        do {
            url = try policy.validatePrivilegedDeletion(path: target.path)
        } catch {
            audit.record(
                action: "target",
                path: target.path,
                bytes: target.bytes,
                method: .permanent,
                outcome: "refused",
                note: error.localizedDescription
            )
            throw error
        }

        let measured = BlockSizer.measure(url).bytes
        let bytes = measured > 0 ? measured : target.bytes

        // Re-check after sizing. The administrator prompt is the only way this
        // target is removed.
        let confirmed: URL
        do {
            confirmed = try policy.validatePrivilegedDeletion(path: url.path)
        } catch {
            audit.record(
                action: "target",
                path: url.path,
                bytes: bytes,
                method: .permanent,
                outcome: "refused",
                note: error.localizedDescription
            )
            throw error
        }

        do {
            try privilegedRemoval(confirmed.path)
        } catch let refusal as CleanRefusal {
            let cancelled = refusal == .authorizationCancelled
            audit.record(
                action: "target",
                path: confirmed.path,
                bytes: bytes,
                method: .permanent,
                outcome: cancelled ? "refused" : "failed",
                note: refusal.localizedDescription
            )
            throw refusal
        } catch {
            audit.record(
                action: "target",
                path: confirmed.path,
                bytes: bytes,
                method: .permanent,
                outcome: "failed",
                note: error.localizedDescription
            )
            throw CleanRefusal.authorizationFailed(error.localizedDescription)
        }

        guard !PathTools.exists(confirmed) else {
            throw CleanRefusal.commandFailed("Administrator deletion did not remove \(confirmed.path)")
        }

        audit.record(
            action: "target",
            path: confirmed.path,
            bytes: bytes,
            method: .permanent,
            outcome: "ok",
            note: "admin · \(target.title)"
        )

        return CleanReceipt(
            path: confirmed.path,
            bytes: bytes,
            method: .permanent,
            removedCount: 1,
            note: "admin",
            timestamp: Date()
        )
    }

    private func remove(_ url: URL, method: CleanMethod) throws {
        switch method {
        case .trash:
            try FileManager.default.trashItem(at: url, resultingItemURL: nil)
        case .permanent:
            try FileManager.default.removeItem(at: url)
        }
    }

    private func pruneDocker(_ target: ScanTarget) throws -> CleanReceipt {
        guard let docker = dockerExecutable else {
            throw CleanRefusal.toolUnavailable("docker")
        }
        let arguments: [String]
        switch target.action {
        case .dockerBuilderPrune: arguments = ["builder", "prune", "-f"]
        case .dockerImagePrune: arguments = ["image", "prune", "-f"]
        case .dockerContainerPrune: arguments = ["container", "prune", "-f"]
        case .dockerUnusedImages: arguments = ["image", "prune", "-a", "-f"]
        default: arguments = []
        }

        let result = CommandRunner.run(executable: docker, arguments: arguments, timeout: 90)
        guard result.succeeded else {
            let message = result.stderr.isEmpty ? result.stdout : result.stderr
            audit.record(
                action: "docker",
                path: target.path,
                bytes: 0,
                method: .permanent,
                outcome: "failed",
                note: message.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            throw CleanRefusal.commandFailed(message.trimmingCharacters(in: .whitespacesAndNewlines))
        }

        let combined = result.stdout + "\n" + result.stderr
        let bytes = Self.reclaimedBytes(from: combined)
        audit.record(
            action: "docker",
            path: target.path,
            bytes: bytes,
            method: .permanent,
            outcome: "ok",
            note: "prune"
        )

        return CleanReceipt(
            path: target.path,
            bytes: bytes,
            method: .permanent,
            removedCount: 1,
            note: combined.trimmingCharacters(in: .whitespacesAndNewlines),
            timestamp: Date()
        )
    }

    static func reclaimedBytes(from text: String) -> Int64 {
        let pattern = "(?i)total reclaimed space:\\s*([0-9.]+)\\s*([kmgt]?b)"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return 0 }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: range) else { return 0 }
        guard let numberRange = Range(match.range(at: 1), in: text),
              let unitRange = Range(match.range(at: 2), in: text),
              let value = Double(text[numberRange]) else { return 0 }

        let unit = String(text[unitRange]).uppercased()
        let multiplier: Double
        switch unit {
        case "KB": multiplier = 1_000
        case "MB": multiplier = 1_000_000
        case "GB": multiplier = 1_000_000_000
        case "TB": multiplier = 1_000_000_000_000
        default: multiplier = 1
        }
        return Int64(value * multiplier)
    }
}

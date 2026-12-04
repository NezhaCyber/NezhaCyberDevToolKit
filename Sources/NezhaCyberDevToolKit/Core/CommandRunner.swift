import Foundation

struct CommandResult: Sendable {
    var status: Int32
    var stdout: String
    var stderr: String
    var timedOut: Bool

    var succeeded: Bool { status == 0 && !timedOut }
}

enum CommandRunner {
    static func run(
        executable: URL,
        arguments: [String],
        timeout: TimeInterval = 8,
        environment: [String: String]? = nil
    ) -> CommandResult {
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        if let environment {
            var merged = ProcessInfo.processInfo.environment
            for (key, value) in environment { merged[key] = value }
            process.environment = merged
        }

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        do {
            try process.run()
        } catch {
            return CommandResult(status: -1, stdout: "", stderr: error.localizedDescription, timedOut: false)
        }

        let collector = OutputCollector()
        let group = DispatchGroup()
        group.enter()
        DispatchQueue.global(qos: .utility).async {
            collector.appendStdout(stdoutPipe.fileHandleForReading.readDataToEndOfFile())
            group.leave()
        }
        group.enter()
        DispatchQueue.global(qos: .utility).async {
            collector.appendStderr(stderrPipe.fileHandleForReading.readDataToEndOfFile())
            group.leave()
        }

        var timedOut = false
        if group.wait(timeout: .now() + timeout) == .timedOut {
            timedOut = true
            process.terminate()
            if group.wait(timeout: .now() + 1) == .timedOut {
                kill(process.processIdentifier, SIGKILL)
                _ = group.wait(timeout: .now() + 1)
            }
        }
        process.waitUntilExit()

        return CommandResult(
            status: timedOut ? -2 : process.terminationStatus,
            stdout: collector.stdout,
            stderr: collector.stderr,
            timedOut: timedOut
        )
    }
}

private final class OutputCollector: @unchecked Sendable {
    private let lock = NSLock()
    private var stdoutData = Data()
    private var stderrData = Data()

    func appendStdout(_ data: Data) {
        lock.lock(); stdoutData.append(data); lock.unlock()
    }

    func appendStderr(_ data: Data) {
        lock.lock(); stderrData.append(data); lock.unlock()
    }

    var stdout: String {
        lock.lock(); defer { lock.unlock() }
        return String(decoding: stdoutData, as: UTF8.self)
    }

    var stderr: String {
        lock.lock(); defer { lock.unlock() }
        return String(decoding: stderrData, as: UTF8.self)
    }
}

enum ShellEnvironment {
    static func searchPaths(
        home: URL,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> [String] {
        var paths = (environment["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin")
            .split(separator: ":")
            .map(String.init)
        let extras = [
            "/opt/homebrew/bin",
            "/opt/homebrew/sbin",
            "/usr/local/bin",
            "/usr/local/sbin",
            home.appendingPathComponent(".local/bin").path,
            home.appendingPathComponent("go/bin").path,
            home.appendingPathComponent(".cargo/bin").path,
            home.appendingPathComponent(".bun/bin").path,
            home.appendingPathComponent(".rbenv/shims").path,
            home.appendingPathComponent(".asdf/shims").path,
            home.appendingPathComponent(".volta/bin").path,
            home.appendingPathComponent(".pub-cache/bin").path
        ]
        for path in extras where !paths.contains(path) {
            paths.append(path)
        }
        return paths
    }

    static func findExecutable(_ name: String, in searchPaths: [String]) -> URL? {
        let manager = FileManager.default
        for directory in searchPaths {
            let candidate = URL(fileURLWithPath: directory).appendingPathComponent(name)
            if manager.isExecutableFile(atPath: candidate.path) {
                return candidate
            }
        }
        return nil
    }
}

enum ProcessWatcher {
    static func snapshot() -> Set<ProcessHabit> {
        let ps = URL(fileURLWithPath: "/bin/ps")
        let result = CommandRunner.run(
            executable: ps,
            arguments: ["-axo", "comm=,args="],
            timeout: 3
        )
        guard result.succeeded else { return [] }
        let text = result.stdout.lowercased()
        var habits: Set<ProcessHabit> = []
        if text.contains("/xcode.app/contents/macos/xcode") || text.contains("/xcodebuild") {
            habits.insert(.xcode)
        }
        if text.contains("android studio.app/") || text.contains("androidstudio") {
            habits.insert(.androidStudio)
        }
        if text.contains("gradledaemon") || text.contains("gradle launcher daemon") {
            habits.insert(.gradle)
        }
        if text.contains("docker desktop.app/") || text.contains("com.docker.backend") {
            habits.insert(.docker)
        }
        if text.contains("flutter_tools") || text.contains("/flutter/bin/flutter") || text.contains("flutter_tools.snapshot") {
            habits.insert(.flutter)
        }
        if text.contains("ollama") || text.contains("lm studio") || text.contains("lmstudio")
            || text.contains("cursor.app/") || text.contains("windsurf.app/") {
            habits.insert(.aiRuntime)
        }
        return habits
    }
}

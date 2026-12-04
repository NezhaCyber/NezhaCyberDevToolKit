import Foundation

struct ToolchainPaths: Sendable {
    var flutterRoot: URL?
    var flutterExecutable: URL?
    var androidSDK: URL?
    var goModuleCache: URL?
    var goBuildCache: URL?
    var dockerExecutable: URL?
    var brewExecutable: URL?
    var brewCache: URL?

    static func resolve(
        home: URL,
        searchPaths: [String],
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> ToolchainPaths {
        var toolchain = ToolchainPaths()

        if let raw = environment["FLUTTER_ROOT"], !raw.isEmpty {
            let root = PathTools.expand(raw, home: home)
            if PathTools.isDirectory(root.appendingPathComponent("bin")) {
                toolchain.flutterRoot = root
                toolchain.flutterExecutable = root.appendingPathComponent("bin/flutter")
            }
        }
        if toolchain.flutterRoot == nil,
           let executable = ShellEnvironment.findExecutable("flutter", in: searchPaths) {
            let resolved = executable.resolvingSymlinksInPath()
            let root = resolved.deletingLastPathComponent().deletingLastPathComponent()
            if PathTools.isDirectory(root.appendingPathComponent("bin")) {
                toolchain.flutterRoot = root
                toolchain.flutterExecutable = resolved
            }
        }
        if toolchain.flutterRoot == nil {
            let fallbacks = ["development/flutter", "flutter", "src/flutter"]
            for relative in fallbacks {
                let candidate = home.appendingPathComponent(relative)
                if PathTools.isDirectory(candidate.appendingPathComponent("bin")) {
                    toolchain.flutterRoot = candidate
                    toolchain.flutterExecutable = candidate.appendingPathComponent("bin/flutter")
                    break
                }
            }
        }

        for key in ["ANDROID_HOME", "ANDROID_SDK_ROOT"] {
            if let raw = environment[key], !raw.isEmpty {
                let sdk = PathTools.expand(raw, home: home)
                if PathTools.isDirectory(sdk) {
                    toolchain.androidSDK = sdk
                    break
                }
            }
        }
        if toolchain.androidSDK == nil {
            let sdk = home.appendingPathComponent("Library/Android/sdk")
            if PathTools.isDirectory(sdk) { toolchain.androidSDK = sdk }
        }

        if let go = ShellEnvironment.findExecutable("go", in: searchPaths) {
            let result = CommandRunner.run(executable: go, arguments: ["env", "GOMODCACHE", "GOCACHE"], timeout: 4)
            if result.succeeded {
                let lines = result.stdout
                    .components(separatedBy: .newlines)
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                if lines.count >= 2, lines[0].hasPrefix("/"), lines[1].hasPrefix("/") {
                    toolchain.goModuleCache = URL(fileURLWithPath: lines[0])
                    toolchain.goBuildCache = URL(fileURLWithPath: lines[1])
                }
            }
        }
        if toolchain.goModuleCache == nil, PathTools.isDirectory(home.appendingPathComponent("go/pkg/mod")) {
            toolchain.goModuleCache = home.appendingPathComponent("go/pkg/mod")
        }
        if toolchain.goBuildCache == nil {
            let cache = home.appendingPathComponent("Library/Caches/go-build")
            if PathTools.isDirectory(cache) { toolchain.goBuildCache = cache }
        }

        toolchain.dockerExecutable = ShellEnvironment.findExecutable("docker", in: searchPaths)

        if let brew = ShellEnvironment.findExecutable("brew", in: searchPaths) {
            toolchain.brewExecutable = brew
            let result = CommandRunner.run(executable: brew, arguments: ["--cache"], timeout: 4)
            if result.succeeded {
                let path = result.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
                if path.hasPrefix("/") && PathTools.isDirectory(URL(fileURLWithPath: path)) {
                    toolchain.brewCache = URL(fileURLWithPath: path)
                }
            }
        }
        if toolchain.brewCache == nil {
            let cache = home.appendingPathComponent("Library/Caches/Homebrew")
            if PathTools.isDirectory(cache) { toolchain.brewCache = cache }
        }

        return toolchain
    }
}

struct ScanContext: Sendable {
    let home: URL
    let workspaceRoots: [URL]
    let exclusions: [URL]
    let searchPaths: [String]
    let environment: [String: String]
    let toolchain: ToolchainPaths

    init(
        home: URL,
        workspaceRoots: [URL],
        exclusions: [URL],
        environment: [String: String] = ProcessInfo.processInfo.environment,
        toolchain: ToolchainPaths? = nil
    ) {
        self.home = home.standardizedFileURL.resolvingSymlinksInPath()
        self.workspaceRoots = workspaceRoots.map { $0.standardizedFileURL.resolvingSymlinksInPath() }
        self.exclusions = exclusions.map { $0.standardizedFileURL.resolvingSymlinksInPath() }
        self.environment = environment
        let paths = ShellEnvironment.searchPaths(home: home, environment: environment)
        self.searchPaths = paths
        self.toolchain = toolchain ?? ToolchainPaths.resolve(home: home, searchPaths: paths, environment: environment)
    }

    func executable(_ name: String) -> URL? {
        ShellEnvironment.findExecutable(name, in: searchPaths)
    }

    func isExcluded(_ url: URL) -> Bool {
        let path = url.standardizedFileURL.path.lowercased()
        for exclusion in exclusions {
            let base = exclusion.standardizedFileURL.path.lowercased()
            if path == base || path.hasPrefix(base + "/") { return true }
        }
        return false
    }

    func homePath(_ relative: String) -> URL {
        home.appendingPathComponent(relative)
    }
}

struct ScanBatch: Sendable {
    var targets: [ScanTarget] = []
    var apks: [ApkFile] = []
}

protocol ScanProvider: Sendable {
    var name: String { get }
    func scan(_ context: ScanContext) -> ScanBatch
}

struct TargetCandidate: Sendable {
    var path: String
    var title: String
    var ecosystem: Ecosystem
    var tier: SafetyTier
    var action: TargetAction = .delete
    var requiresAdmin: Bool = false
}

enum TargetFactory {
    static func materialize(_ candidates: [TargetCandidate]) -> [ScanTarget] {
        var seen = Set<String>()
        var unique: [TargetCandidate] = []
        for candidate in candidates {
            let key = candidate.path.lowercased()
            guard seen.insert(key).inserted else { continue }
            guard FileManager.default.fileExists(atPath: candidate.path) else { continue }
            unique.append(candidate)
        }
        guard !unique.isEmpty else { return [] }

        var output = [ScanTarget?](repeating: nil, count: unique.count)
        let lock = NSLock()
        DispatchQueue.concurrentPerform(iterations: unique.count) { index in
            let candidate = unique[index]
            let size = BlockSizer.measure(path: candidate.path)
            guard size.bytes > 0 || size.files > 0 else { return }
            let target = ScanTarget(
                title: candidate.title,
                path: candidate.path,
                ecosystem: candidate.ecosystem,
                tier: candidate.tier,
                bytes: size.bytes,
                fileCount: size.files,
                modifiedAt: size.newest,
                action: candidate.action,
                requiresAdmin: candidate.requiresAdmin
            )
            lock.lock()
            output[index] = target
            lock.unlock()
        }
        return output.compactMap { $0 }
    }

    static func virtual(
        title: String,
        path: String,
        ecosystem: Ecosystem,
        tier: SafetyTier,
        bytes: Int64,
        fileCount: Int,
        action: TargetAction
    ) -> ScanTarget? {
        guard bytes > 0 || action.isDocker else { return nil }
        return ScanTarget(
            title: title,
            path: path,
            ecosystem: ecosystem,
            tier: tier,
            bytes: bytes,
            fileCount: fileCount,
            modifiedAt: nil,
            action: action
        )
    }
}

enum WorkspaceWalker {
    static let defaultSkipNames: Set<String> = [
        ".git", ".hg", ".svn", "node_modules", "Pods", "DerivedData", "build",
        ".dart_tool", ".gradle", ".symlinks", "Carthage", ".build", "dist",
        ".next", ".nuxt", ".venv", "venv", "target", "vendor", ".bundle"
    ]

    static func walk(
        root: URL,
        maxDepth: Int,
        context: ScanContext,
        skipNames: Set<String> = WorkspaceWalker.defaultSkipNames,
        includeHidden: Bool = false,
        visit: (URL, Int) -> Void
    ) {
        var stack: [(URL, Int)] = [(root, 0)]
        while let (url, depth) = stack.popLast() {
            visit(url, depth)
            guard depth < maxDepth else { continue }
            let children = (try? FileManager.default.contentsOfDirectory(
                at: url,
                includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey],
                options: [.skipsPackageDescendants]
            )) ?? []
            for child in children {
                if context.isExcluded(child) { continue }
                let name = child.lastPathComponent
                if skipNames.contains(name) { continue }
                if !includeHidden && name.hasPrefix(".") { continue }
                guard BlockSizer.isRealDirectory(child) else { continue }
                stack.append((child, depth + 1))
            }
        }
    }
}

enum FileCandidates {
    static func buildDirectories(in project: URL, depth: Int = 2) -> [URL] {
        var found: [URL] = []
        let direct = project.appendingPathComponent("build")
        if PathTools.isDirectory(direct) { found.append(direct) }

        let manager = FileManager.default
        guard let children = try? manager.contentsOfDirectory(
            at: project,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) else { return found }

        for child in children where BlockSizer.isRealDirectory(child) {
            let nested = child.appendingPathComponent("build")
            if PathTools.isDirectory(nested) { found.append(nested) }
            guard depth > 1, let grandchildren = try? manager.contentsOfDirectory(
                at: child,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            ) else { continue }
            for grandchild in grandchildren where BlockSizer.isRealDirectory(grandchild) {
                let deeper = grandchild.appendingPathComponent("build")
                if PathTools.isDirectory(deeper) { found.append(deeper) }
            }
        }
        return found
    }
}

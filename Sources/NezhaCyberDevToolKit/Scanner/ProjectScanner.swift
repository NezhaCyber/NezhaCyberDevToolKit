import Foundation

struct ProjectScanner: ScanProvider {
    let name = "workspace.projects"

    enum Kind: String, Sendable, Hashable {
        case flutter
        case android
        case node
        case ruby
        case php
    }

    struct Project: Sendable {
        let root: URL
        let workspaceRoot: URL
        let relative: String
        let kinds: Set<Kind>

        var displayName: String {
            relative.isEmpty ? root.lastPathComponent : relative
        }
    }

    func scan(_ context: ScanContext) -> ScanBatch {
        var projects: [Project] = []
        var seen = Set<String>()

        for root in context.workspaceRoots {
            WorkspaceWalker.walk(root: root, maxDepth: 4, context: context) { url, _ in
                let kinds = Self.detectKinds(in: url)
                guard !kinds.isEmpty else { return }
                let key = url.path.lowercased()
                guard seen.insert(key).inserted else { return }
                projects.append(Project(
                    root: url,
                    workspaceRoot: root,
                    relative: Self.relativePath(of: url, under: root),
                    kinds: kinds
                ))
            }
        }

        var candidates: [TargetCandidate] = []
        for project in projects {
            candidates.append(contentsOf: Self.candidates(for: project))
        }

        return ScanBatch(
            targets: TargetFactory.materialize(candidates),
            apks: ApkFinder.find(context: context, projects: projects)
        )
    }

    static func detectKinds(in directory: URL) -> Set<Kind> {
        let manager = FileManager.default
        var kinds = Set<Kind>()

        func has(_ name: String) -> Bool {
            manager.fileExists(atPath: directory.appendingPathComponent(name).path)
        }

        if has("pubspec.yaml") { kinds.insert(.flutter) }
        if has("package.json") { kinds.insert(.node) }
        if has("Gemfile") { kinds.insert(.ruby) }
        if has("composer.json") { kinds.insert(.php) }
        for marker in ["settings.gradle", "settings.gradle.kts", "build.gradle", "build.gradle.kts", "gradlew"] {
            if has(marker) {
                kinds.insert(.android)
                break
            }
        }
        return kinds
    }

    static func relativePath(of url: URL, under root: URL) -> String {
        let rootPath = root.standardizedFileURL.path
        let path = url.standardizedFileURL.path
        guard path.hasPrefix(rootPath + "/") else { return url.lastPathComponent }
        return String(path.dropFirst(rootPath.count + 1))
    }

    private static func candidates(for project: Project) -> [TargetCandidate] {
        let display = project.displayName
        var output: [TargetCandidate] = []

        if project.kinds.contains(.flutter) {
            output.append(TargetCandidate(
                path: project.root.appendingPathComponent("build").path,
                title: "\(display)/build",
                ecosystem: .flutter,
                tier: .rebuild
            ))
            output.append(TargetCandidate(
                path: project.root.appendingPathComponent(".dart_tool").path,
                title: "\(display)/.dart_tool",
                ecosystem: .flutter,
                tier: .rebuild
            ))
        }

        if project.kinds.contains(.node) {
            output.append(TargetCandidate(
                path: project.root.appendingPathComponent("node_modules").path,
                title: "\(display)/node_modules",
                ecosystem: .node,
                tier: .rebuild
            ))
        }

        if project.kinds.contains(.ruby) {
            output.append(TargetCandidate(
                path: project.root.appendingPathComponent("vendor/bundle").path,
                title: "\(display)/vendor/bundle",
                ecosystem: .ruby,
                tier: .rebuild
            ))
        }

        if project.kinds.contains(.php) {
            output.append(TargetCandidate(
                path: project.root.appendingPathComponent("vendor").path,
                title: "\(display)/vendor",
                ecosystem: .php,
                tier: .rebuild
            ))
            output.append(TargetCandidate(
                path: project.root.appendingPathComponent("bootstrap/cache").path,
                title: "\(display)/bootstrap/cache",
                ecosystem: .php,
                tier: .safe
            ))
        }

        if project.kinds.contains(.android) {
            for build in FileCandidates.buildDirectories(in: project.root) {
                let relative = relativePath(of: build, under: project.root)
                output.append(TargetCandidate(
                    path: build.path,
                    title: "\(display)/\(relative)",
                    ecosystem: .android,
                    tier: .rebuild
                ))
            }
            output.append(TargetCandidate(
                path: project.root.appendingPathComponent(".gradle").path,
                title: "\(display)/.gradle",
                ecosystem: .android,
                tier: .safe
            ))
        }

        return output
    }
}

enum ApkFinder {
    static func find(context: ScanContext, projects: [ProjectScanner.Project]) -> [ApkFile] {
        var results: [ApkFile] = []
        var seen = Set<String>()

        for root in context.workspaceRoots {
            var stack: [URL] = [root]
            while let directory = stack.popLast() {
                let children = (try? FileManager.default.contentsOfDirectory(
                    at: directory,
                    includingPropertiesForKeys: nil,
                    options: [.skipsHiddenFiles, .skipsPackageDescendants]
                )) ?? []

                for child in children {
                    if context.isExcluded(child) { continue }
                    let name = child.lastPathComponent

                    if name == "build" && BlockSizer.isRealDirectory(child) {
                        for apk in collect(in: child) {
                            let key = apk.path.lowercased()
                            guard seen.insert(key).inserted else { continue }
                            var item = apk
                            item.project = projectLabel(for: apk.path, root: root, projects: projects)
                            results.append(item)
                        }
                        continue
                    }

                    if name.hasPrefix(".") { continue }
                    if WorkspaceWalker.defaultSkipNames.contains(name) { continue }
                    if BlockSizer.isRealDirectory(child) {
                        stack.append(child)
                    }
                }
            }
        }

        return results
    }

    private static func collect(in buildDirectory: URL) -> [ApkFile] {
        var found: [ApkFile] = []
        var stack: [URL] = [buildDirectory]
        while let directory = stack.popLast() {
            let children = (try? FileManager.default.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles, .skipsPackageDescendants]
            )) ?? []
            for child in children {
                if BlockSizer.isRealDirectory(child) {
                    stack.append(child)
                    continue
                }
                guard child.pathExtension.lowercased() == "apk" else { continue }
                guard let info = BlockSizer.info(at: child.path), (info.st_mode & S_IFMT) == S_IFREG else { continue }
                let size = BlockSizer.measure(child)
                guard size.bytes > 0 else { continue }
                found.append(ApkFile(path: child.path, project: "", bytes: size.bytes, modifiedAt: size.newest))
            }
        }
        return found
    }

    private static func projectLabel(for path: String, root: URL, projects: [ProjectScanner.Project]) -> String {
        let lowered = path.lowercased()
        let matches = projects
            .filter { lowered.hasPrefix($0.root.standardizedFileURL.path.lowercased() + "/") }
            .sorted { $0.root.path.count < $1.root.path.count }

        if let flutter = matches.first(where: { $0.kinds.contains(.flutter) }) {
            return flutter.displayName
        }
        if let first = matches.first {
            return first.displayName
        }

        let rootPath = root.standardizedFileURL.path
        var components = path
            .dropFirst(rootPath.count)
            .split(separator: "/")
            .map(String.init)
        if let build = components.lastIndex(of: "build") {
            components = Array(components[..<build])
        }
        if components.isEmpty { return root.lastPathComponent }
        return components.joined(separator: "/")
    }
}

enum ScanRunner {
    static let providers: [any ScanProvider] = [
        FlutterCacheScanner(),
        AndroidCacheScanner(),
        XcodeCacheScanner(),
        NodeCacheScanner(),
        GoCacheScanner(),
        PythonCacheScanner(),
        RustCacheScanner(),
        JavaCacheScanner(),
        DotNetCacheScanner(),
        NativeCacheScanner(),
        AICacheScanner(),
        AgentCacheScanner(),
        DockerScanner(),
        SystemCacheScanner(),
        RubyPHPScanner(),
        ProjectScanner()
    ]

    static var providerCount: Int { providers.count }

    static func run(
        context: ScanContext,
        onBatch: (ScanBatch, ScanProgress) async -> Void
    ) async {
        await withTaskGroup(of: ScanBatch.self) { group in
            for provider in providers {
                group.addTask {
                    provider.scan(context)
                }
            }

            var completed = 0
            var itemsFound = 0
            for await batch in group {
                completed += 1
                itemsFound += batch.targets.count + batch.apks.count
                await onBatch(
                    batch,
                    ScanProgress(completed: completed, total: providers.count, itemsFound: itemsFound)
                )
            }
        }
    }
}

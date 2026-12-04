import Foundation

enum CacheCatalog {
    static func fixedRoots(home: URL) -> [URL] {
        [
            home.appendingPathComponent(".npm"),
            home.appendingPathComponent("Library/Caches/pnpm"),
            home.appendingPathComponent("Library/Caches/Yarn"),
            home.appendingPathComponent(".yarn/berry/cache"),
            home.appendingPathComponent(".bun/install/cache"),
            home.appendingPathComponent(".pub-cache"),
            home.appendingPathComponent(".gradle/caches"),
            home.appendingPathComponent(".gradle/wrapper/dists"),
            home.appendingPathComponent(".gradle/daemon"),
            home.appendingPathComponent(".android/build-cache"),
            home.appendingPathComponent(".android/cache"),
            home.appendingPathComponent("Library/Caches/Google"),
            home.appendingPathComponent("Library/Logs/Google"),
            home.appendingPathComponent("Library/Developer/Xcode/DerivedData"),
            home.appendingPathComponent("Library/Developer/Xcode/Archives"),
            home.appendingPathComponent("Library/Developer/Xcode/iOS DeviceSupport"),
            home.appendingPathComponent("Library/Developer/CoreSimulator/Caches"),
            home.appendingPathComponent("Library/Caches/com.apple.dt.Xcode"),
            home.appendingPathComponent("Library/Caches/CocoaPods"),
            home.appendingPathComponent(".cocoapods/repos"),
            home.appendingPathComponent("go/pkg/mod"),
            home.appendingPathComponent("Library/Caches/go-build"),
            home.appendingPathComponent(".gem"),
            home.appendingPathComponent(".bundle/cache"),
            home.appendingPathComponent("Library/Caches/composer"),
            home.appendingPathComponent(".composer/cache"),
            home.appendingPathComponent("Library/Containers/com.docker.docker/Data/vms/0/data")
        ]
    }

    static func allowedRoots(home: URL, toolchain: ToolchainPaths) -> [URL] {
        var roots = fixedRoots(home: home)
        if let flutter = toolchain.flutterRoot {
            roots.append(flutter.appendingPathComponent("bin/cache"))
        }
        if let sdk = toolchain.androidSDK {
            roots.append(sdk.appendingPathComponent("system-images"))
            roots.append(sdk.appendingPathComponent("ndk"))
        }
        if let go = toolchain.goModuleCache {
            roots.append(go)
            roots.append(go.appendingPathComponent("cache"))
        }
        if let goBuild = toolchain.goBuildCache {
            roots.append(goBuild)
        }
        if let brew = toolchain.brewCache {
            roots.append(brew)
        }
        return roots
    }
}

struct PathGuard: Sendable {
    static let approvedComponents: Set<String> = [
        "node_modules", "build", "deriveddata", ".dart_tool",
        ".gradle", "vendor", ".pub-cache", "pods"
    ]

    let home: URL
    let workspaceRoots: [URL]
    let allowedRoots: [URL]
    let protectedExact: Set<String>
    let protectedSubtrees: [String]

    init(home: URL, workspaceRoots: [URL], toolchain: ToolchainPaths = ToolchainPaths()) {
        let resolvedHome = home.standardizedFileURL.resolvingSymlinksInPath()
        self.home = resolvedHome
        self.workspaceRoots = workspaceRoots.map { $0.standardizedFileURL.resolvingSymlinksInPath() }
        self.allowedRoots = CacheCatalog.allowedRoots(home: home, toolchain: toolchain)
            .map { $0.standardizedFileURL.resolvingSymlinksInPath() }

        let homePath = resolvedHome.path
        var exact: [String] = ["/", "/Users", homePath]
        for relative in ["Desktop", "Documents", "Downloads", ".ssh", ".gnupg", ".aws"] {
            exact.append(homePath + "/" + relative)
        }

        var subtrees: [String] = [
            "/System", "/Applications", "/Library", "/bin", "/sbin",
            "/usr", "/etc", "/var", "/private", "/opt", "/dev"
        ]
        for relative in [
            "Desktop", "Documents", "Downloads", ".ssh", ".gnupg", ".aws",
            "Library/Keychains", "Library/Messages", "Library/Mail",
            "Library/Safari", "Library/Mobile Documents"
        ] {
            subtrees.append(homePath + "/" + relative)
        }

        self.protectedExact = Set(exact.map { $0.lowercased() })
        self.protectedSubtrees = subtrees.map { $0.lowercased() }
    }

    func validateDeletion(path: String) throws -> URL {
        let raw = URL(fileURLWithPath: path)
        guard let info = BlockSizer.info(at: path) else {
            throw CleanRefusal.missing(path)
        }
        let kind = info.st_mode & S_IFMT
        if kind == S_IFLNK { throw CleanRefusal.symbolicLink(path) }
        guard kind == S_IFDIR else { throw CleanRefusal.outsideAllowlist(path) }

        let canonical = raw.standardizedFileURL.resolvingSymlinksInPath()
        let lowered = canonical.path.lowercased()

        try ensureNotProtected(canonical, lowered: lowered)

        if isAncestorOfWorkspaceRoot(lowered) {
            throw CleanRefusal.protectedPath(canonical.path)
        }

        if allowedRoots.contains(where: { contains($0, canonical) }) {
            return canonical
        }

        if isApprovedWorkspaceArtifact(canonical) {
            return canonical
        }

        throw CleanRefusal.outsideAllowlist(canonical.path)
    }

    func validateAPK(path: String) throws -> URL {
        guard path.lowercased().hasSuffix(".apk") else {
            throw CleanRefusal.outsideAllowlist(path)
        }
        guard let info = BlockSizer.info(at: path) else {
            throw CleanRefusal.missing(path)
        }
        guard (info.st_mode & S_IFMT) == S_IFREG else {
            throw CleanRefusal.symbolicLink(path)
        }

        let canonical = URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath()
        let lowered = canonical.path.lowercased()
        try ensureNotProtected(canonical, lowered: lowered)

        for root in workspaceRoots where contains(root, canonical) {
            let relative = canonical.path.dropFirst(root.standardizedFileURL.path.count)
            let components = relative.split(separator: "/").map { $0.lowercased() }
            if components.contains("build") {
                return canonical
            }
        }

        throw CleanRefusal.outsideAllowlist(canonical.path)
    }

    private func contains(_ root: URL, _ target: URL) -> Bool {
        let base = root.standardizedFileURL.resolvingSymlinksInPath().path.lowercased()
        let path = target.path.lowercased()
        return path == base || path.hasPrefix(base + "/")
    }

    private func ensureNotProtected(_ canonical: URL, lowered: String) throws {
        if protectedExact.contains(lowered) {
            throw CleanRefusal.protectedPath(canonical.path)
        }
        for subtree in protectedSubtrees where lowered == subtree || lowered.hasPrefix(subtree + "/") {
            throw CleanRefusal.protectedPath(canonical.path)
        }

        let components = canonical.path.split(separator: "/").map(String.init)
        for component in components {
            let name = component.lowercased()
            if name == ".git" || name == ".ssh" || name == ".gnupg" || name == ".aws" {
                throw CleanRefusal.protectedPath(canonical.path)
            }
        }

        let gitDirectory = canonical.appendingPathComponent(".git")
        if PathTools.exists(gitDirectory) {
            throw CleanRefusal.protectedPath(canonical.path)
        }
    }

    private func isAncestorOfWorkspaceRoot(_ lowered: String) -> Bool {
        for root in workspaceRoots {
            let rootPath = root.standardizedFileURL.path.lowercased()
            if rootPath == lowered || rootPath.hasPrefix(lowered + "/") {
                return true
            }
        }
        return false
    }

    private func isApprovedWorkspaceArtifact(_ canonical: URL) -> Bool {
        let path = canonical.path.lowercased()
        for root in workspaceRoots {
            let rootPath = root.standardizedFileURL.path
            guard path.hasPrefix(rootPath.lowercased() + "/") else { continue }
            let relative = canonical.path.dropFirst(rootPath.count)
            let components = relative.split(separator: "/").map { $0.lowercased() }
            guard !components.isEmpty else { continue }
            if components.contains(where: { Self.approvedComponents.contains($0) }) {
                return true
            }
            for index in 0..<max(0, components.count - 1) {
                if components[index] == "bootstrap" && components[index + 1] == "cache" {
                    return true
                }
            }
        }
        return false
    }
}

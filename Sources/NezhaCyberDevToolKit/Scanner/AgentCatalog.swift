import Foundation

/// AI coding tools and desktop assistants that the app reports on. Caches are
/// deliberately narrow: configuration, sessions, skills, MCP definitions,
/// plugins and user history are never registered as cleanup targets.
enum AgentID: String, CaseIterable, Hashable, Sendable {
    case claudeCode = "claude-code"
    case openCode = "opencode"
    case antigravity = "antigravity"
    case qwen = "qwen"
    case gemini = "gemini"
    case codex = "codex"
    case copilot = "copilot"
    case aider = "aider"
    case cursorAgent = "cursor-agent"
    case doubao = "doubao"
    case workBuddy = "workbuddy"
    case deepSeekHarness = "deepseek-harness"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .claudeCode: return "Claude Code"
        case .openCode: return "OpenCode"
        case .antigravity: return "Antigravity CLI"
        case .qwen: return "Qwen Code"
        case .gemini: return "Gemini CLI"
        case .codex: return "Codex CLI"
        case .copilot: return "GitHub Copilot CLI"
        case .aider: return "Aider"
        case .cursorAgent: return "Cursor Agent"
        case .doubao: return "Doubao"
        case .workBuddy: return "WorkBuddy"
        case .deepSeekHarness: return "DeepSeek Harness"
        }
    }

    var symbolName: String {
        switch self {
        case .claudeCode: return "sparkles"
        case .openCode: return "terminal"
        case .antigravity: return "wand.and.stars"
        case .qwen: return "paperplane"
        case .gemini: return "diamond"
        case .codex: return "chevron.left.forwardslash.chevron.right"
        case .copilot: return "airplane"
        case .aider: return "wrench.and.screwdriver"
        case .cursorAgent: return "cursorarrow.rays"
        case .doubao: return "bubble.left.and.bubble.right"
        case .workBuddy: return "person.crop.circle.badge.checkmark"
        case .deepSeekHarness: return "brain.head.profile"
        }
    }
}

struct AgentCacheSpec: Sendable, Equatable {
    let title: String
    let path: String
    let tier: SafetyTier
}

struct AgentDefinition: Sendable {
    let id: AgentID
    let name: String
    let symbol: String
    let executables: [String]
    let appPaths: [String]
    let installPaths: [String]
    let processTokens: [String]
    let cacheSpecs: [AgentCacheSpec]
}

struct AgentSnapshot: Sendable, Equatable {
    let id: AgentID
    let installed: Bool
    let running: Bool
    let processCount: Int
    let memoryBytes: Int64
    let executablePath: String?
    let appPath: String?
    let installPath: String?
}

struct AgentCacheStatus: Identifiable, Sendable, Equatable {
    var id: String { path }
    let title: String
    let path: String
    let tier: SafetyTier
    let bytes: Int64
    let fileCount: Int
    let modifiedAt: Date?
    let targetID: UUID?
}

enum AgentRuntimeState: Sendable, Equatable {
    case running
    case installed
    case cachesOnly
    case notInstalled
}

struct AgentStatus: Identifiable, Sendable, Equatable {
    let id: AgentID
    let name: String
    let symbol: String
    let installed: Bool
    let running: Bool
    let processCount: Int
    let memoryBytes: Int64
    let executablePath: String?
    let appPath: String?
    let installPath: String?
    let caches: [AgentCacheStatus]

    var cacheBytes: Int64 {
        caches.reduce(0) { $0 + $1.bytes }
    }

    var cacheFileCount: Int {
        caches.reduce(0) { $0 + $1.fileCount }
    }

    var cleanableCaches: [AgentCacheStatus] {
        caches.filter { $0.targetID != nil && $0.bytes > 0 }
    }

    var state: AgentRuntimeState {
        if running { return .running }
        if installed { return .installed }
        if cacheBytes > 0 { return .cachesOnly }
        return .notInstalled
    }
}

enum AgentCatalog {
    /// Components that must never be deleted even if a provider accidentally
    /// hands their parent directory to the cleanup engine.
    static let protectedComponents: Set<String> = [
        "skills", "mcp", "plugins", "extensions"
    ]

    static func definitions(home: URL) -> [AgentDefinition] {
        [
            AgentDefinition(
                id: .claudeCode,
                name: AgentID.claudeCode.displayName,
                symbol: AgentID.claudeCode.symbolName,
                executables: ["claude"],
                appPaths: ["/Applications/Claude.app"],
                installPaths: [".claude"],
                processTokens: ["claude"],
                cacheSpecs: [
                    cache(home, "Claude Code cache", ".claude/cache", .safe),
                    cache(home, "Claude Code paste cache", ".claude/paste-cache", .safe),
                    cache(home, "Claude Code shell snapshots", ".claude/shell-snapshots", .safe),
                    cache(home, "Claude Code telemetry cache", ".claude/telemetry", .safe),
                    cache(home, "Claude Code stats cache", ".claude/statsig", .safe),
                    cache(home, "Claude CLI Node cache", "Library/Caches/claude-cli-nodejs", .safe)
                ]
            ),
            AgentDefinition(
                id: .openCode,
                name: AgentID.openCode.displayName,
                symbol: AgentID.openCode.symbolName,
                executables: ["opencode"],
                appPaths: [],
                installPaths: [".config/opencode", ".local/share/opencode"],
                processTokens: ["opencode"],
                cacheSpecs: [
                    cache(home, "OpenCode download cache", ".cache/opencode", .safe),
                    cache(home, "OpenCode logs", ".local/share/opencode/log", .safe),
                    cache(home, "OpenCode undo snapshots", ".local/share/opencode/snapshot", .caution)
                ]
            ),
            AgentDefinition(
                id: .antigravity,
                name: AgentID.antigravity.displayName,
                symbol: AgentID.antigravity.symbolName,
                executables: ["antigravity", "antigravity-cli"],
                appPaths: ["/Applications/Antigravity.app"],
                installPaths: [".gemini/antigravity-cli"],
                processTokens: ["antigravity"],
                cacheSpecs: [
                    cache(home, "Antigravity CLI cache", ".gemini/antigravity-cli/cache", .safe),
                    cache(home, "Antigravity CLI logs", ".gemini/antigravity-cli/log", .safe),
                    cache(home, "Antigravity CLI crashes", ".gemini/antigravity-cli/crashes", .safe),
                    cache(home, "Antigravity cache (XDG)", ".cache/antigravity", .safe)
                ]
            ),
            AgentDefinition(
                id: .qwen,
                name: AgentID.qwen.displayName,
                symbol: AgentID.qwen.symbolName,
                executables: ["qwen", "qwen-code"],
                appPaths: [],
                installPaths: [".qwen"],
                processTokens: ["qwen"],
                cacheSpecs: [
                    cache(home, "Qwen cache", ".qwen/cache", .safe),
                    cache(home, "Qwen logs", ".qwen/logs", .safe),
                    cache(home, "Qwen cache (XDG)", ".cache/qwen", .safe)
                ]
            ),
            AgentDefinition(
                id: .gemini,
                name: AgentID.gemini.displayName,
                symbol: AgentID.gemini.symbolName,
                executables: ["gemini"],
                appPaths: [],
                installPaths: [],
                processTokens: ["gemini"],
                cacheSpecs: [
                    cache(home, "Gemini CLI cache", ".gemini/cache", .safe),
                    cache(home, "Gemini CLI temporary files", ".gemini/tmp", .safe),
                    cache(home, "Gemini CLI logs", ".gemini/logs", .safe)
                ]
            ),
            AgentDefinition(
                id: .codex,
                name: AgentID.codex.displayName,
                symbol: AgentID.codex.symbolName,
                executables: ["codex"],
                appPaths: [],
                installPaths: [".codex"],
                processTokens: ["codex"],
                cacheSpecs: [
                    cache(home, "Codex cache", ".codex/cache", .safe),
                    cache(home, "Codex logs", ".codex/log", .safe),
                    cache(home, "Codex temporary files", ".codex/tmp", .safe)
                ]
            ),
            AgentDefinition(
                id: .copilot,
                name: AgentID.copilot.displayName,
                symbol: AgentID.copilot.symbolName,
                executables: ["copilot", "github-copilot"],
                appPaths: [],
                installPaths: [".copilot"],
                processTokens: ["copilot"],
                cacheSpecs: [
                    cache(home, "Copilot CLI cache", ".copilot/cache", .safe),
                    cache(home, "Copilot CLI logs", ".copilot/logs", .safe),
                    cache(home, "Copilot cache (XDG)", ".cache/copilot", .safe)
                ]
            ),
            AgentDefinition(
                id: .aider,
                name: AgentID.aider.displayName,
                symbol: AgentID.aider.symbolName,
                executables: ["aider"],
                appPaths: [],
                installPaths: [".aider"],
                processTokens: ["aider"],
                cacheSpecs: [
                    cache(home, "Aider cache", ".aider/cache", .safe),
                    cache(home, "Aider logs", ".aider/logs", .safe),
                    cache(home, "Aider cache (XDG)", ".cache/aider", .safe)
                ]
            ),
            AgentDefinition(
                id: .cursorAgent,
                name: AgentID.cursorAgent.displayName,
                symbol: AgentID.cursorAgent.symbolName,
                executables: ["cursor-agent"],
                appPaths: [],
                installPaths: [".cursor-agent"],
                processTokens: ["cursor-agent", "cursor agent"],
                cacheSpecs: [
                    cache(home, "Cursor Agent cache", ".cursor-agent/cache", .safe),
                    cache(home, "Cursor Agent logs", ".cursor-agent/logs", .safe),
                    cache(home, "Cursor Agent cache (XDG)", ".cache/cursor-agent", .safe)
                ]
            ),
            AgentDefinition(
                id: .doubao,
                name: AgentID.doubao.displayName,
                symbol: AgentID.doubao.symbolName,
                executables: [],
                appPaths: ["/Applications/Doubao.app"],
                installPaths: [],
                processTokens: ["doubao.app", "com.bot.pc.doubao"],
                cacheSpecs: [
                    cache(home, "Doubao cache", "Library/Caches/com.bot.pc.doubao", .safe),
                    cache(home, "Doubao GPU cache", "Library/Application Support/Doubao/Default/GPUCache", .safe),
                    cache(home, "Doubao Dawn cache", "Library/Application Support/Doubao/Default/DawnGraphiteCache", .safe),
                    cache(home, "Doubao WebGPU cache", "Library/Application Support/Doubao/Default/DawnWebGPUCache", .safe),
                    cache(home, "Doubao script cache", "Library/Application Support/Doubao/Default/Service Worker/ScriptCache", .safe),
                    cache(home, "Doubao shared dictionary cache", "Library/Application Support/Doubao/Default/Shared Dictionary/cache", .safe),
                    cache(home, "Doubao shader cache", "Library/Application Support/Doubao/ShaderCache", .safe)
                ]
            ),
            AgentDefinition(
                id: .workBuddy,
                name: AgentID.workBuddy.displayName,
                symbol: AgentID.workBuddy.symbolName,
                executables: [],
                appPaths: ["/Applications/WorkBuddy.app"],
                installPaths: [],
                processTokens: ["workbuddy"],
                cacheSpecs: [
                    cache(home, "WorkBuddy cache", "Library/Caches/com.tencent.workbuddy.mac", .safe)
                ]
            ),
            AgentDefinition(
                id: .deepSeekHarness,
                name: AgentID.deepSeekHarness.displayName,
                symbol: AgentID.deepSeekHarness.symbolName,
                executables: ["dsh"],
                appPaths: ["/Applications/DeepSeek Harness.app"],
                installPaths: [".dsh"],
                processTokens: ["deepseek harness", "com.deepseek.dsh", "/dsh"],
                cacheSpecs: [
                    cache(home, "DeepSeek Harness cache", ".dsh/cache", .safe),
                    cache(home, "DeepSeek Harness speech models", ".dsh/speech-to-text", .caution),
                    cache(home, "DeepSeek Harness cache (Library)", "Library/Caches/com.deepseek.dsh", .safe),
                    cache(home, "DeepSeek Harness GPU cache", "Library/Application Support/DeepSeek Harness/GPUCache", .safe)
                ]
            )
        ]
    }

    static func cacheRoots(home: URL) -> [URL] {
        var seen = Set<String>()
        var roots: [URL] = []
        for definition in definitions(home: home) {
            for spec in definition.cacheSpecs where seen.insert(spec.path.lowercased()).inserted {
                roots.append(URL(fileURLWithPath: spec.path, isDirectory: true))
            }
        }
        return roots
    }

    static func cacheCandidates(home: URL) -> [TargetCandidate] {
        var seen = Set<String>()
        var candidates: [TargetCandidate] = []
        for definition in definitions(home: home) {
            for spec in definition.cacheSpecs where seen.insert(spec.path.lowercased()).inserted {
                candidates.append(TargetCandidate(
                    path: spec.path,
                    title: "\(definition.name) · \(spec.title)",
                    ecosystem: .agent,
                    tier: spec.tier
                ))
            }
        }
        return candidates
    }

    static func isProtectedPath(_ path: String, home: URL) -> Bool {
        let lowered = path.lowercased()
        let homePath = home.standardizedFileURL.path.lowercased()
        let protectedSubtrees = [
            homePath + "/.claude/skills",
            homePath + "/.claude/plugins",
            homePath + "/.claude/projects",
            homePath + "/.claude/sessions",
            homePath + "/.gemini/config",
            homePath + "/.dsh/profiles",
            homePath + "/.dsh/sessions",
            homePath + "/.dsh/attachments",
            homePath + "/.dsh/storages"
        ]
        if protectedSubtrees.contains(where: { lowered == $0 || lowered.hasPrefix($0 + "/") }) {
            return true
        }
        let components = lowered.split(separator: "/").map(String.init)
        if components.contains(where: { protectedComponents.contains($0) }) {
            return true
        }
        return lowered.contains("opencode.db")
    }

    static func statuses(
        home: URL,
        snapshots: [AgentSnapshot],
        targets: [ScanTarget]
    ) -> [AgentStatus] {
        let byID = Dictionary(uniqueKeysWithValues: snapshots.map { ($0.id, $0) })
        return definitions(home: home).map { definition in
            let snapshot = byID[definition.id]
            let caches = definition.cacheSpecs.compactMap { spec -> AgentCacheStatus? in
                guard let target = targets.first(where: { $0.path == spec.path }) else {
                    return nil
                }
                return AgentCacheStatus(
                    title: spec.title,
                    path: spec.path,
                    tier: spec.tier,
                    bytes: target.bytes,
                    fileCount: target.fileCount,
                    modifiedAt: target.modifiedAt,
                    targetID: target.id
                )
            }
            return AgentStatus(
                id: definition.id,
                name: definition.name,
                symbol: definition.symbol,
                installed: snapshot?.installed ?? false,
                running: snapshot?.running ?? false,
                processCount: snapshot?.processCount ?? 0,
                memoryBytes: snapshot?.memoryBytes ?? 0,
                executablePath: snapshot?.executablePath,
                appPath: snapshot?.appPath,
                installPath: snapshot?.installPath,
                caches: caches
            )
        }
    }

    private static func cache(
        _ home: URL,
        _ title: String,
        _ relativePath: String,
        _ tier: SafetyTier
    ) -> AgentCacheSpec {
        AgentCacheSpec(
            title: title,
            path: home.appendingPathComponent(relativePath).path,
            tier: tier
        )
    }
}

enum AgentDetector {
    static func snapshots(home: URL) -> [AgentSnapshot] {
        let definitions = AgentCatalog.definitions(home: home)
        let processes = readProcesses()
        let searchPaths = ShellEnvironment.searchPaths(
            home: home,
            environment: ProcessInfo.processInfo.environment
        )

        return definitions.map { definition in
            let executable = definition.executables.first {
                ShellEnvironment.findExecutable($0, in: searchPaths) != nil
            }
            let appPath = definition.appPaths.first {
                FileManager.default.fileExists(atPath: $0)
            }
            let installPath = definition.installPaths.first {
                FileManager.default.fileExists(atPath: home.appendingPathComponent($0).path)
            }.map { home.appendingPathComponent($0).path }
            let matching = processes.filter { process in
                let command = process.command.lowercased()
                return definition.processTokens.contains { command.contains($0) }
            }
            return AgentSnapshot(
                id: definition.id,
                installed: executable != nil || appPath != nil || installPath != nil,
                running: !matching.isEmpty,
                processCount: matching.count,
                memoryBytes: matching.reduce(0) { $0 + $1.memoryBytes },
                executablePath: executable.flatMap {
                    ShellEnvironment.findExecutable($0, in: searchPaths)?.path
                },
                appPath: appPath,
                installPath: installPath
            )
        }
    }

    private struct ProcessEntry {
        let pid: Int32
        let memoryBytes: Int64
        let command: String
    }

    private static func readProcesses() -> [ProcessEntry] {
        let result = CommandRunner.run(
            executable: URL(fileURLWithPath: "/bin/ps"),
            arguments: ["-axo", "pid=,rss=,args="],
            timeout: 4
        )
        guard result.succeeded else { return [] }
        guard let regex = try? NSRegularExpression(pattern: #"^\s*(\d+)\s+(\d+)\s+(.+)$"#) else {
            return []
        }

        var entries: [ProcessEntry] = []
        for line in result.stdout.components(separatedBy: .newlines) {
            guard let match = regex.firstMatch(
                in: line,
                range: NSRange(line.startIndex..<line.endIndex, in: line)
            ) else { continue }
            func value(_ index: Int) -> String? {
                guard let range = Range(match.range(at: index), in: line) else { return nil }
                return String(line[range])
            }
            guard let pidText = value(1),
                  let rssText = value(2),
                  let command = value(3),
                  let pid = Int32(pidText),
                  let rss = Int64(rssText) else { continue }
            entries.append(ProcessEntry(
                pid: pid,
                memoryBytes: rss * 1024,
                command: command
            ))
        }
        return entries
    }
}

struct AgentCacheScanner: ScanProvider {
    let name = "ai.agents"

    func scan(_ context: ScanContext) -> ScanBatch {
        ScanBatch(targets: TargetFactory.materialize(AgentCatalog.cacheCandidates(home: context.home)))
    }
}

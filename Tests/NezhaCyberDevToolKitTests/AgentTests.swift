import XCTest
@testable import NezhaCyberDevToolKit

final class AgentTests: NezhaTestCase {
    func testCatalogCoversTheRequestedTools() {
        let workspace = try! makeWorkspace()
        let definitions = AgentCatalog.definitions(home: workspace.root)
        let ids = Set(definitions.map(\.id))
        XCTAssertTrue(ids.contains(.claudeCode))
        XCTAssertTrue(ids.contains(.openCode))
        XCTAssertTrue(ids.contains(.antigravity))
        XCTAssertTrue(ids.contains(.qwen))
        XCTAssertTrue(ids.contains(.doubao))
        XCTAssertTrue(ids.contains(.workBuddy))
        XCTAssertTrue(ids.contains(.deepSeekHarness))
    }

    func testCacheCandidatesUseTheAgentEcosystem() throws {
        let workspace = try makeWorkspace()
        _ = try workspace.file(".claude/cache/blob", bytes: 8_192)
        _ = try workspace.file(".local/share/opencode/log/session.log", bytes: 4_096)
        _ = try workspace.file(".dsh/cache/attachments/blob", bytes: 4_096)
        _ = try workspace.file(".gemini/antigravity-cli/cache/blob", bytes: 4_096)

        let context = ScanContext(
            home: workspace.root,
            workspaceRoots: [],
            exclusions: [],
            environment: ["PATH": "/usr/bin:/bin"],
            toolchain: ToolchainPaths()
        )
        let batch = AgentCacheScanner().scan(context)
        XCTAssertFalse(batch.targets.isEmpty)
        XCTAssertTrue(batch.targets.allSatisfy { $0.ecosystem == .agent })
        XCTAssertTrue(batch.targets.contains { $0.path.hasSuffix("/.claude/cache") })
        XCTAssertTrue(batch.targets.contains { $0.path.hasSuffix("/.local/share/opencode/log") })
    }

    func testSkillsMCPPluginsAndSessionsAreProtected() throws {
        let workspace = try makeWorkspace()
        let pathGuard = PathGuard(home: workspace.root, workspaceRoots: [])

        let protected = [
            try workspace.directory(".claude/skills"),
            try workspace.directory(".claude/plugins"),
            try workspace.directory(".gemini/config/skills"),
            try workspace.directory(".dsh/profiles"),
            try workspace.directory(".dsh/sessions")
        ]

        for path in protected {
            XCTAssertThrowsError(try pathGuard.validateDeletion(path: path.path)) { error in
                guard let refusal = error as? CleanRefusal,
                      case .protectedPath = refusal else {
                    return XCTFail("Expected protected path for \(path.path), got \(error)")
                }
            }
        }
    }

    func testRegisteredCachesNeverPointAtUserKnowledge() {
        let workspace = try! makeWorkspace()
        let forbidden: Set<String> = [
            "skills", "mcp", "plugins", "extensions", "sessions", "projects", "profiles", "attachments"
        ]
        for definition in AgentCatalog.definitions(home: workspace.root) {
            for cache in definition.cacheSpecs {
                let components = Set(
                    URL(fileURLWithPath: cache.path)
                        .pathComponents
                        .map { $0.lowercased() }
                )
                XCTAssertTrue(
                    components.isDisjoint(with: forbidden),
                    "\(cache.path) exposes a protected component"
                )
            }
        }
    }

    func testStatusJoinsMeasuredCaches() throws {
        let workspace = try makeWorkspace()
        _ = try workspace.file(".claude/cache/blob", bytes: 16_384)
        let context = ScanContext(
            home: workspace.root,
            workspaceRoots: [],
            exclusions: [],
            environment: ["PATH": "/usr/bin:/bin"],
            toolchain: ToolchainPaths()
        )
        let targets = AgentCacheScanner().scan(context).targets
        let statuses = AgentCatalog.statuses(home: workspace.root, snapshots: [], targets: targets)
        let claude = try XCTUnwrap(statuses.first { $0.id == .claudeCode })
        XCTAssertEqual(claude.state, .cachesOnly)
        XCTAssertGreaterThan(claude.cacheBytes, 0)
        XCTAssertEqual(claude.cleanableCaches.count, 1)
    }
}

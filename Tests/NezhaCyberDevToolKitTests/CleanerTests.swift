import Foundation
import XCTest
@testable import NezhaCyberDevToolKit

final class CleanerTests: NezhaTestCase {
    private func makeEngine(workspace: TempWorkspace, projects: URL) -> CleanEngine {
        CleanEngine(
            paths: AppPaths(home: workspace.root),
            workspaceRoots: [projects],
            toolchain: ToolchainPaths()
        )
    }

    func testPermanentCleanRemovesArtifactAndWritesAudit() throws {
        let workspace = try makeWorkspace()
        let projects = try workspace.directory("Projects")
        let nodeModules = try workspace.directory("Projects/app/node_modules")
        try workspace.file("Projects/app/node_modules/lib/index.js", bytes: 8192)
        let engine = makeEngine(workspace: workspace, projects: projects)
        let size = BlockSizer.measure(nodeModules)

        let target = ScanTarget(
            title: "app/node_modules",
            path: nodeModules.path,
            ecosystem: .node,
            tier: .rebuild,
            bytes: size.bytes,
            fileCount: size.files,
            modifiedAt: size.newest
        )
        let receipt = try engine.clean(target: target, method: .permanent)

        XCTAssertFalse(FileManager.default.fileExists(atPath: nodeModules.path))
        XCTAssertGreaterThan(receipt.bytes, 0)
        let log = try String(contentsOf: AppPaths(home: workspace.root).auditLogFile, encoding: .utf8)
        XCTAssertTrue(log.contains("permanent"))
        XCTAssertTrue(log.contains("node_modules"))
    }

    func testRefusedTargetRemainsOnDisk() throws {
        let workspace = try makeWorkspace()
        let projects = try workspace.directory("Projects")
        let app = try workspace.directory("Projects/app")
        let engine = makeEngine(workspace: workspace, projects: projects)

        let target = ScanTarget(
            title: "app",
            path: app.path,
            ecosystem: .node,
            tier: .rebuild,
            bytes: 4096,
            fileCount: 1,
            modifiedAt: nil
        )

        XCTAssertThrowsError(try engine.clean(target: target, method: .permanent))
        XCTAssertTrue(FileManager.default.fileExists(atPath: app.path))
        let log = try String(contentsOf: AppPaths(home: workspace.root).auditLogFile, encoding: .utf8)
        XCTAssertTrue(log.contains("refused"))
    }

    func testSweepRemovesOnlyAPKs() throws {
        let workspace = try makeWorkspace()
        let projects = try workspace.directory("Projects")
        try workspace.file("Projects/app/build/app/outputs/flutter-apk/app-debug.apk", bytes: 2048)
        try workspace.file("Projects/app/build/app/outputs/flutter-apk/app-release.apk", bytes: 4096)
        let source = try workspace.file("Projects/app/lib/main.dart", bytes: 256)
        let engine = makeEngine(workspace: workspace, projects: projects)

        let apks = [
            ApkFile(path: workspace.root.appendingPathComponent("Projects/app/build/app/outputs/flutter-apk/app-debug.apk").path, project: "app", bytes: 2048, modifiedAt: nil),
            ApkFile(path: workspace.root.appendingPathComponent("Projects/app/build/app/outputs/flutter-apk/app-release.apk").path, project: "app", bytes: 4096, modifiedAt: nil)
        ]
        let result = engine.sweep(apks: apks, method: .permanent)

        XCTAssertEqual(result.removedCount, 2)
        XCTAssertTrue(result.failures.isEmpty)
        XCTAssertGreaterThan(result.bytes, 0)
        XCTAssertTrue(FileManager.default.fileExists(atPath: source.path))
    }

    func testCleanReceiptUsesFreshMeasurement() throws {
        let workspace = try makeWorkspace()
        let projects = try workspace.directory("Projects")
        let nodeModules = try workspace.directory("Projects/app/node_modules")
        try workspace.file("Projects/app/node_modules/lib/index.js", bytes: 32 * 1024)
        let engine = makeEngine(workspace: workspace, projects: projects)

        let stale = ScanTarget(
            title: "app/node_modules",
            path: nodeModules.path,
            ecosystem: .node,
            tier: .rebuild,
            bytes: 1,
            fileCount: 0,
            modifiedAt: nil
        )
        let receipt = try engine.clean(target: stale, method: .permanent)

        XCTAssertGreaterThan(receipt.bytes, 1)
        XCTAssertFalse(FileManager.default.fileExists(atPath: nodeModules.path))
    }

    func testAdminCleanupUsesAuthorizationAndPermanentMethod() throws {
        let workspace = try makeWorkspace()
        let systemRoot = try workspace.directory("Library/Caches/Homebrew")
        try workspace.file("Library/Caches/Homebrew/cache.bin", bytes: 8192)
        let engine = CleanEngine(
            paths: AppPaths(home: workspace.root),
            workspaceRoots: [],
            toolchain: ToolchainPaths(),
            systemRoots: [systemRoot],
            privilegedRemoval: { path in
                try FileManager.default.removeItem(atPath: path)
            }
        )
        let target = ScanTarget(
            title: "Homebrew shared cache",
            path: systemRoot.path,
            ecosystem: .system,
            tier: .safe,
            bytes: 1,
            fileCount: 1,
            modifiedAt: nil,
            requiresAdmin: true
        )

        let receipt = try engine.clean(target: target, method: .trash)

        XCTAssertEqual(receipt.method, .permanent)
        XCTAssertGreaterThan(receipt.bytes, 1)
        XCTAssertFalse(FileManager.default.fileExists(atPath: systemRoot.path))
        let log = try String(contentsOf: AppPaths(home: workspace.root).auditLogFile, encoding: .utf8)
        XCTAssertTrue(log.contains("admin"))
    }

    func testAdminCleanupCancellationLeavesTargetAndAuditsRefusal() throws {
        let workspace = try makeWorkspace()
        let systemRoot = try workspace.directory("Library/Caches/Homebrew")
        try workspace.file("Library/Caches/Homebrew/cache.bin", bytes: 4096)
        let engine = CleanEngine(
            paths: AppPaths(home: workspace.root),
            workspaceRoots: [],
            toolchain: ToolchainPaths(),
            systemRoots: [systemRoot],
            privilegedRemoval: { _ in
                throw CleanRefusal.authorizationCancelled
            }
        )
        let target = ScanTarget(
            title: "Homebrew shared cache",
            path: systemRoot.path,
            ecosystem: .system,
            tier: .safe,
            bytes: 4096,
            fileCount: 1,
            modifiedAt: nil,
            requiresAdmin: true
        )

        XCTAssertThrowsError(try engine.clean(target: target, method: .trash)) { error in
            guard let refusal = error as? CleanRefusal, case .authorizationCancelled = refusal else {
                return XCTFail("expected authorizationCancelled, got \(error)")
            }
        }
        XCTAssertTrue(FileManager.default.fileExists(atPath: systemRoot.path))
        let log = try String(contentsOf: AppPaths(home: workspace.root).auditLogFile, encoding: .utf8)
        XCTAssertTrue(log.contains("refused"))
    }

    func testPrivilegedDeleteScriptEscapesPath() throws {
        let script = try PrivilegedDelete.script(for: "/tmp/cache\"quote\\backslash")
        XCTAssertTrue(script.contains("quoted form of"))
        XCTAssertTrue(script.contains("administrator privileges"))
        XCTAssertTrue(script.contains("cache\\\"quote\\\\backslash"))
        XCTAssertThrowsError(try PrivilegedDelete.script(for: "/tmp/bad\npath"))
    }

    func testAuditLogRotation() throws {
        let workspace = try makeWorkspace()
        let paths = AppPaths(home: workspace.root)
        let audit = AuditLog(paths: paths, limit: 100)

        for index in 0..<12 {
            audit.record(
                action: "target",
                path: "/tmp/example-\(index)",
                bytes: 1024,
                method: .trash,
                outcome: "ok"
            )
        }

        XCTAssertTrue(FileManager.default.fileExists(atPath: paths.rotatedAuditLogFile.path))
        let current = try String(contentsOf: paths.auditLogFile, encoding: .utf8)
        XCTAssertTrue(current.contains("target"))
    }

    func testDockerReclaimedBytesParsing() {
        XCTAssertEqual(CleanEngine.reclaimedBytes(from: "Total reclaimed space: 1.2GB"), 1_200_000_000)
        XCTAssertEqual(CleanEngine.reclaimedBytes(from: "total reclaimed space: 512MB"), 512_000_000)
        XCTAssertEqual(CleanEngine.reclaimedBytes(from: "Deleted build cache objects"), 0)
        XCTAssertEqual(DockerSizeParser.bytes("1.5GB"), 1_500_000_000)
        XCTAssertEqual(DockerSizeParser.bytes("N/A"), 0)
    }
}

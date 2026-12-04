import Foundation
import XCTest
@testable import NezhaCyberDevToolKit

final class PathGuardTests: NezhaTestCase {
    func testWorkspaceArtifactsAreAllowed() throws {
        let workspace = try makeWorkspace()
        let projects = try workspace.directory("Projects")
        try workspace.file("Projects/app/node_modules/pkg/index.js", bytes: 2048)
        try workspace.file("Projects/app/bootstrap/cache/config.php", bytes: 512)
        let guardrail = PathGuard(home: workspace.root, workspaceRoots: [projects])

        XCTAssertNoThrow(try guardrail.validateDeletion(path: projects.appendingPathComponent("app/node_modules").path))
        XCTAssertNoThrow(try guardrail.validateDeletion(path: projects.appendingPathComponent("app/bootstrap/cache").path))
    }

    func testProjectRootAndHomeAreProtected() throws {
        let workspace = try makeWorkspace()
        let projects = try workspace.directory("Projects")
        let app = try workspace.directory("Projects/app")
        try workspace.directory("Projects/app/.git")
        let guardrail = PathGuard(home: workspace.root, workspaceRoots: [projects])

        XCTAssertThrowsError(try guardrail.validateDeletion(path: app.path)) { error in
            guard let refusal = error as? CleanRefusal, case .protectedPath = refusal else {
                return XCTFail("expected protectedPath, got \(error)")
            }
        }
        XCTAssertThrowsError(try guardrail.validateDeletion(path: workspace.root.path)) { error in
            guard let refusal = error as? CleanRefusal, case .protectedPath = refusal else {
                return XCTFail("expected protectedPath, got \(error)")
            }
        }
        XCTAssertThrowsError(try guardrail.validateDeletion(path: projects.path)) { error in
            guard let refusal = error as? CleanRefusal, case .protectedPath = refusal else {
                return XCTFail("expected protectedPath, got \(error)")
            }
        }
    }

    func testSensitiveFoldersAreProtected() throws {
        let workspace = try makeWorkspace()
        let ssh = try workspace.directory(".ssh")
        let desktop = try workspace.directory("Desktop")
        let guardrail = PathGuard(home: workspace.root, workspaceRoots: [])

        XCTAssertThrowsError(try guardrail.validateDeletion(path: ssh.path))
        XCTAssertThrowsError(try guardrail.validateDeletion(path: desktop.path))
    }

    func testOutsideWorkspaceIsRejected() throws {
        let workspace = try makeWorkspace()
        let projects = try workspace.directory("Projects")
        try workspace.file("Elsewhere/data.bin", bytes: 4096)
        let guardrail = PathGuard(home: workspace.root, workspaceRoots: [projects])

        XCTAssertThrowsError(try guardrail.validateDeletion(path: workspace.root.appendingPathComponent("Elsewhere").path)) { error in
            guard let refusal = error as? CleanRefusal, case .outsideAllowlist = refusal else {
                return XCTFail("expected outsideAllowlist, got \(error)")
            }
        }
    }

    func testSymlinkedTargetIsRejected() throws {
        let workspace = try makeWorkspace()
        let projects = try workspace.directory("Projects")
        let external = try workspace.directory("External")
        let link = workspace.root.appendingPathComponent("Projects/app-link")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: external)
        let guardrail = PathGuard(home: workspace.root, workspaceRoots: [projects])

        XCTAssertThrowsError(try guardrail.validateDeletion(path: link.path)) { error in
            guard let refusal = error as? CleanRefusal, case .symbolicLink = refusal else {
                return XCTFail("expected symbolicLink, got \(error)")
            }
        }
    }

    func testKnownCacheRootIsAllowed() throws {
        let workspace = try makeWorkspace()
        try workspace.file(".npm/_cacache/entry.bin", bytes: 1024)
        let guardrail = PathGuard(home: workspace.root, workspaceRoots: [])

        XCTAssertNoThrow(try guardrail.validateDeletion(path: workspace.root.appendingPathComponent(".npm").path))
    }

    func testAPKAllowlist() throws {
        let workspace = try makeWorkspace()
        let projects = try workspace.directory("Projects")
        try workspace.file("Projects/app/build/app/outputs/flutter-apk/app-release.apk", bytes: 4096)
        try workspace.file("Projects/app/src/readme.apk", bytes: 4096)
        let guardrail = PathGuard(home: workspace.root, workspaceRoots: [projects])

        XCTAssertNoThrow(try guardrail.validateAPK(path: projects.appendingPathComponent("app/build/app/outputs/flutter-apk/app-release.apk").path))
        XCTAssertThrowsError(try guardrail.validateAPK(path: projects.appendingPathComponent("app/src/readme.apk").path))
        XCTAssertThrowsError(try guardrail.validateAPK(path: workspace.root.appendingPathComponent("Elsewhere/app.apk").path))
    }

    func testPrivilegedSystemRootsAreSeparateFromNormalDeletion() throws {
        let workspace = try makeWorkspace()
        let systemRoot = try workspace.directory("Library/Caches/Homebrew")
        try workspace.file("Library/Caches/Homebrew/cache.bin", bytes: 4096)
        let sibling = try workspace.directory("Library/Caches/Other")
        let guardrail = PathGuard(
            home: workspace.root,
            workspaceRoots: [],
            systemRoots: [systemRoot]
        )

        XCTAssertNoThrow(try guardrail.validatePrivilegedDeletion(path: systemRoot.path))
        XCTAssertThrowsError(try guardrail.validatePrivilegedDeletion(path: sibling.path))
        XCTAssertThrowsError(try guardrail.validateDeletion(path: systemRoot.path))
    }

    func testGitComponentIsRejected() throws {
        let workspace = try makeWorkspace()
        let projects = try workspace.directory("Projects")
        try workspace.file("Projects/app/build/.git/config", bytes: 128)
        let guardrail = PathGuard(home: workspace.root, workspaceRoots: [projects])

        XCTAssertThrowsError(try guardrail.validateDeletion(path: projects.appendingPathComponent("app/build").path))
    }
}

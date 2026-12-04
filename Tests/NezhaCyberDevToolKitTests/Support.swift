import Foundation
import XCTest
@testable import NezhaCyberDevToolKit

final class TempWorkspace {
    let root: URL
    private let manager = FileManager.default

    init() throws {
        let base = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent(".build/test-tmp", isDirectory: true)
        try manager.createDirectory(at: base, withIntermediateDirectories: true)
        root = base.appendingPathComponent("nezha-tests-\(UUID().uuidString)", isDirectory: true)
        try manager.createDirectory(at: root, withIntermediateDirectories: true)
    }

    func directory(_ relative: String) throws -> URL {
        let url = root.appendingPathComponent(relative, isDirectory: true)
        try manager.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @discardableResult
    func file(_ relative: String, bytes: Int = 4096) throws -> URL {
        let url = root.appendingPathComponent(relative)
        try manager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(repeating: 0x5A, count: bytes).write(to: url)
        return url
    }

    func symlink(_ relative: String, to target: URL) throws {
        let url = root.appendingPathComponent(relative)
        try manager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try manager.createSymbolicLink(at: url, withDestinationURL: target)
    }

    func destroy() {
        try? manager.removeItem(at: root)
    }
}

class NezhaTestCase: XCTestCase {
    func makeWorkspace() throws -> TempWorkspace {
        let workspace = try TempWorkspace()
        addTeardownBlock {
            workspace.destroy()
        }
        return workspace
    }

    func canonicalPath(_ url: URL) -> String {
        url.standardizedFileURL.resolvingSymlinksInPath().path
    }

    func makeTestContext(workspace: TempWorkspace, roots: [URL]) -> ScanContext {
        ScanContext(
            home: workspace.root,
            workspaceRoots: roots,
            exclusions: [],
            environment: ["PATH": "/usr/bin:/bin:/usr/sbin:/sbin"],
            toolchain: ToolchainPaths()
        )
    }
}

import Foundation
import XCTest
@testable import NezhaCyberDevToolKit

final class ScannerTests: NezhaTestCase {
    func testFlutterProjectDiscoveryAndAPKDetection() throws {
        let workspace = try makeWorkspace()
        let projects = try workspace.directory("Projects")
        try workspace.file("Projects/shop/pubspec.yaml", bytes: 128)
        try workspace.file("Projects/shop/build/app/outputs/flutter-apk/app-release.apk", bytes: 4096)
        try workspace.file("Projects/shop/lib/main.dart", bytes: 128)
        try workspace.file("Projects/shop/node_modules/build/ignored.apk", bytes: 4096)
        try workspace.file("Projects/shop/docs/not-an-apk.txt", bytes: 64)

        let context = makeTestContext(workspace: workspace, roots: [projects])
        let batch = ProjectScanner().scan(context)

        XCTAssertEqual(batch.apks.count, 1)
        XCTAssertEqual(batch.apks.first?.project, "shop")
        XCTAssertEqual(batch.apks.first?.bytes ?? 0 > 0, true)

        let paths = batch.targets.map { $0.path }
        XCTAssertTrue(paths.contains(canonicalPath(projects.appendingPathComponent("shop/build"))))
        XCTAssertFalse(paths.contains(canonicalPath(projects.appendingPathComponent("shop/node_modules"))))
    }

    func testNodeProjectDetection() throws {
        let workspace = try makeWorkspace()
        let projects = try workspace.directory("Projects")
        try workspace.file("Projects/api/package.json", bytes: 64)
        try workspace.file("Projects/api/node_modules/express/index.js", bytes: 1024)

        let context = makeTestContext(workspace: workspace, roots: [projects])
        let batch = ProjectScanner().scan(context)

        XCTAssertTrue(batch.targets.contains { $0.path == canonicalPath(projects.appendingPathComponent("api/node_modules")) })
        XCTAssertTrue(batch.apks.isEmpty)
    }

    func testAPKProjectLabelPrefersFlutterRoot() throws {
        let workspace = try makeWorkspace()
        let projects = try workspace.directory("Projects")
        try workspace.file("Projects/mobile/pubspec.yaml", bytes: 64)
        let apk = try workspace.file("Projects/mobile/android/app/build/outputs/apk/release/app-release.apk", bytes: 2048)
        let flutterRoot = projects.appendingPathComponent("mobile")
        let androidRoot = projects.appendingPathComponent("mobile/android")
        try workspace.file("Projects/mobile/android/settings.gradle", bytes: 64)

        let context = makeTestContext(workspace: workspace, roots: [projects])
        let apks = ApkFinder.find(
            context: context,
            projects: [
                ProjectScanner.Project(root: flutterRoot, workspaceRoot: projects, relative: "mobile", kinds: [.flutter]),
                ProjectScanner.Project(root: androidRoot, workspaceRoot: projects, relative: "mobile/android", kinds: [.android])
            ]
        )

        XCTAssertEqual(apks.count, 1)
        XCTAssertEqual(apks.first?.path, canonicalPath(apk))
        XCTAssertEqual(apks.first?.project, "mobile")
    }


    func testXcodeProviderReadsDerivedDataProjectName() throws {
        let workspace = try makeWorkspace()
        let derived = try workspace.directory("Library/Developer/Xcode/DerivedData/MyFlutterApp-abcdef")
        try workspace.file("Library/Developer/Xcode/DerivedData/MyFlutterApp-abcdef/Build/Intermediates/file.o", bytes: 4096)
        let plist: [String: Any] = ["DBGName": "MyFlutterApp"]
        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .binary, options: 0)
        try data.write(to: derived.appendingPathComponent("info.plist"))

        let context = ScanContext(
            home: workspace.root,
            workspaceRoots: [],
            exclusions: [],
            environment: ["PATH": "/usr/bin:/bin"],
            toolchain: ToolchainPaths()
        )
        let batch = XcodeCacheScanner().scan(context)

        XCTAssertTrue(batch.targets.contains { $0.title == "DerivedData · MyFlutterApp" })
        XCTAssertTrue(batch.targets.allSatisfy { $0.ecosystem == .xcode })
    }

    func testFlutterProviderUsesSDKAndPubCache() throws {
        let workspace = try makeWorkspace()
        try workspace.file(".pub-cache/hosted/pub.dev/pkg/lib.dart", bytes: 1024)
        let sdk = try workspace.directory("flutter-sdk")
        try workspace.file("flutter-sdk/bin/cache/artifacts/engine.dill", bytes: 4096)

        var toolchain = ToolchainPaths()
        toolchain.flutterRoot = sdk
        let context = ScanContext(
            home: workspace.root,
            workspaceRoots: [],
            exclusions: [],
            environment: ["PATH": "/usr/bin:/bin"],
            toolchain: toolchain
        )
        let batch = FlutterCacheScanner().scan(context)
        let titles = Set(batch.targets.map { $0.title })

        XCTAssertTrue(titles.contains("Pub cache"))
        XCTAssertTrue(titles.contains("Flutter SDK engine cache"))
    }

    func testAIAndLanguageCachesAreDiscovered() throws {
        let workspace = try makeWorkspace()
        try workspace.file(".cache/huggingface/hub/models--demo/model.bin", bytes: 4096)
        try workspace.file(".cache/huggingface/token", bytes: 32)
        try workspace.file(".ollama/models/blobs/sha", bytes: 4096)
        try workspace.file(".cache/pip/http-cache/entry", bytes: 1024)
        try workspace.file(".cargo/registry/cache/crate.crate", bytes: 1024)
        try workspace.file(".m2/repository/org/example/artifact.jar", bytes: 1024)
        try workspace.file(".nuget/packages/package.nupkg", bytes: 1024)

        let context = ScanContext(
            home: workspace.root,
            workspaceRoots: [],
            exclusions: [],
            environment: ["PATH": "/usr/bin:/bin"],
            toolchain: ToolchainPaths()
        )

        let ai = AICacheScanner().scan(context)
        let aiPaths = ai.targets.map(\.path)
        XCTAssertTrue(aiPaths.contains(canonicalPath(workspace.root.appendingPathComponent(".cache/huggingface/hub"))))
        XCTAssertTrue(aiPaths.contains(canonicalPath(workspace.root.appendingPathComponent(".ollama/models"))))
        XCTAssertFalse(aiPaths.contains(canonicalPath(workspace.root.appendingPathComponent(".cache/huggingface"))))

        let python = PythonCacheScanner().scan(context)
        XCTAssertTrue(python.targets.contains { $0.title.hasPrefix("pip cache") })
        XCTAssertTrue(RustCacheScanner().scan(context).targets.contains { $0.title == "Cargo registry cache" })
        XCTAssertTrue(JavaCacheScanner().scan(context).targets.contains { $0.title == "Maven local repository" })
        XCTAssertTrue(DotNetCacheScanner().scan(context).targets.contains { $0.title == "NuGet global packages" })
    }

    func testEmptyWorkspaceProducesNothing() throws {
        let workspace = try makeWorkspace()
        let projects = try workspace.directory("Projects")
        let context = makeTestContext(workspace: workspace, roots: [projects])

        let batch = ProjectScanner().scan(context)

        XCTAssertTrue(batch.targets.isEmpty)
        XCTAssertTrue(batch.apks.isEmpty)
    }

    func testExclusionsSkipSubtrees() throws {
        let workspace = try makeWorkspace()
        let projects = try workspace.directory("Projects")
        let ignored = try workspace.directory("Projects/ignored")
        try workspace.file("Projects/ignored/app/node_modules/x.js", bytes: 512)
        try workspace.file("Projects/ignored/app/package.json", bytes: 64)

        let context = ScanContext(
            home: workspace.root,
            workspaceRoots: [projects],
            exclusions: [ignored],
            environment: ["PATH": "/usr/bin:/bin"],
            toolchain: ToolchainPaths()
        )
        let batch = ProjectScanner().scan(context)

        XCTAssertTrue(batch.targets.isEmpty)
    }
}

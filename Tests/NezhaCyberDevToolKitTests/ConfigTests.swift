import Foundation
import XCTest
@testable import NezhaCyberDevToolKit

final class ConfigTests: NezhaTestCase {
    private let sample = AppConfig(
        workspaceRoots: ["~/Projects", "/Volumes/Work"],
        exclusions: ["~/Library", "/private/tmp"],
        deletionMethod: .permanent,
        autoCleanSafeCaches: true,
        strictProcessGuard: true,
        language: .chinese,
        rescanOnOpen: false,
        pinPopover: true,
        showSizeInMenuBar: false,
        monitorInterval: .thirtyMinutes
    )

    func testTOMLRoundTrip() {
        let text = TOML.encodeConfig(sample)
        XCTAssertEqual(TOML.decodeConfig(text), sample)
        XCTAssertTrue(text.contains("deletion_method = \"permanent\""))
        XCTAssertTrue(text.contains("monitor_interval = \"thirtyMinutes\""))
    }

    func testInvalidValuesFallBackToDefaults() throws {
        let text = """
        # user edited file
        deletion_method = "shred"
        language = "fr"
        workspace_roots = ["~/A", "~/B"]
        auto_clean_safe_caches = maybe
        """
        let config = try XCTUnwrap(TOML.decodeConfig(text))
        XCTAssertEqual(config.deletionMethod, .trash)
        XCTAssertEqual(config.language, .system)
        XCTAssertEqual(config.workspaceRoots, ["~/A", "~/B"])
        XCTAssertFalse(config.autoCleanSafeCaches)
    }

    func testConfigStorePersists() throws {
        let workspace = try makeWorkspace()
        let paths = AppPaths(home: workspace.root)
        let store = ConfigStore(paths: paths)

        XCTAssertTrue(store.save(sample))
        XCTAssertTrue(FileManager.default.fileExists(atPath: paths.configFile.path))
        XCTAssertEqual(store.load(), sample)
    }

    func testWorkspaceResolutionSkipsMissingFolders() throws {
        let workspace = try makeWorkspace()
        try workspace.directory("Code")
        var config = AppConfig.defaults
        config.workspaceRoots = ["~/Code", "~/DoesNotExist"]

        let resolved = config.resolvedWorkspaceRoots(home: workspace.root)

        XCTAssertEqual(resolved.count, 1)
        XCTAssertEqual(resolved.first?.lastPathComponent, "Code")
    }

    func testEveryStringKeyIsTranslated() {
        for key in TextKey.allCases {
            let english = L10n.text(key, .en)
            let chinese = L10n.text(key, .zh)
            XCTAssertFalse(english.isEmpty, "empty EN for \(key)")
            XCTAssertFalse(chinese.isEmpty, "empty ZH for \(key)")
            XCTAssertNotEqual(english, key.rawValue, "missing EN for \(key)")
            XCTAssertNotEqual(chinese, key.rawValue, "missing ZH for \(key)")
        }
    }

    func testLanguageResolution() {
        XCTAssertEqual(AppLanguage.english.resolve(preferredLanguages: ["zh-Hans"]), .en)
        XCTAssertEqual(AppLanguage.chinese.resolve(preferredLanguages: ["en-US"]), .zh)
        XCTAssertEqual(AppLanguage.system.resolve(preferredLanguages: ["zh-Hant-TW"]), .zh)
        XCTAssertEqual(AppLanguage.system.resolve(preferredLanguages: ["de-DE"]), .en)
    }
}

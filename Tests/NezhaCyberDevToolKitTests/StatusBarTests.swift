import XCTest
@testable import NezhaCyberDevToolKit

final class StatusBarTests: XCTestCase {
    private let progress = ScanProgress(completed: 5, total: 15, itemsFound: 12)

    private func make(
        showSize: Bool = true,
        size: Int64 = 30_700_000_000,
        items: Int = 24,
        scanning: Bool = false,
        language: ResolvedLanguage = .en
    ) -> StatusBarPresentation {
        StatusBarPresentation.make(
            showSize: showSize,
            totalReclaimable: size,
            itemCount: items,
            lastScanText: "just now",
            scanning: scanning,
            scanProgress: progress,
            language: language
        )
    }

    func testTitleReflectsSizePreference() {
        XCTAssertEqual(make(showSize: true).title, "30.7 GB")
        XCTAssertEqual(make(showSize: false).title, "")
    }

    func testScanningOnlyShowsEllipsisWhenNothingIsKnown() {
        XCTAssertEqual(make(size: 0, items: 0, scanning: true).title, "…")
        XCTAssertEqual(make(scanning: true).title, "30.7 GB")
    }

    func testScanningPhaseAndProgress() {
        let presentation = make(scanning: true)
        XCTAssertTrue(presentation.isScanning)
        XCTAssertEqual(presentation.progress, 5.0 / 15.0, accuracy: 0.0001)
        XCTAssertEqual(make().progress, 0)
        XCTAssertFalse(make().isScanning)
    }

    func testProgressIsClampedWhenTheProviderCountIsUnknown() {
        let unknown = StatusBarPresentation.make(
            showSize: true,
            totalReclaimable: 1_000,
            itemCount: 1,
            lastScanText: "just now",
            scanning: true,
            scanProgress: ScanProgress(completed: 0, total: 0, itemsFound: 0),
            language: .en
        )
        XCTAssertEqual(unknown.progress, 0)
        XCTAssertEqual(unknown.title, "1 KB")
    }

    func testTooltipCarriesExactBytesAndItemCount() {
        let presentation = make()
        XCTAssertTrue(presentation.tooltip.contains("30.7 GB"))
        XCTAssertTrue(presentation.tooltip.contains("24 items"))
        XCTAssertTrue(presentation.tooltip.contains(ByteFormat.exact(30_700_000_000)))
        XCTAssertTrue(presentation.accessibilityLabel.contains("24 items"))
    }

    func testScanningTooltipReportsProviderProgress() {
        let presentation = make(scanning: true)
        XCTAssertTrue(presentation.tooltip.contains("5 of 15"))
        XCTAssertTrue(presentation.menuDetail.contains("5 of 15"))
    }

    func testChineseWordingIsUsedWhenRequested() {
        let presentation = make(language: .zh)
        XCTAssertTrue(presentation.tooltip.contains("缓存管理器"))
        XCTAssertTrue(presentation.menuHeader.contains("可回收"))
        XCTAssertTrue(presentation.menuDetail.contains("24 项"))
        XCTAssertTrue(presentation.accessibilityLabel.contains("缓存管理器"))
    }

    func testEmptyStateExplainsThatNothingWasFound() {
        let presentation = make(size: 0, items: 0)
        XCTAssertEqual(presentation.tooltip, L10n.text(.statusBarEmpty, .en))
        XCTAssertEqual(presentation.menuHeader, "0 B reclaimable")
    }

    func testScreenshotRequestParsing() {
        let request = ScreenshotRequest.parse([
            "/Applications/App.app/Contents/MacOS/App",
            "--screenshot", "session",
            "--screenshot-dir", "/tmp/nezha",
            "--screenshot-language", "zh"
        ])
        XCTAssertEqual(request?.mode, .session)
        XCTAssertEqual(request?.directory.path, "/tmp/nezha")
        XCTAssertEqual(request?.language, .zh)

        XCTAssertNil(ScreenshotRequest.parse(["--screenshot", "unknown"]))
        XCTAssertNil(ScreenshotRequest.parse(["--nothing"]))
    }
}

import Foundation
import XCTest
@testable import NezhaCyberDevToolKit

final class BlockSizerTests: NezhaTestCase {
    func testRegularFileCountsAllocatedBytes() throws {
        let workspace = try makeWorkspace()
        let file = try workspace.file("payload.bin", bytes: 128 * 1024)

        let snapshot = BlockSizer.measure(file)

        XCTAssertEqual(snapshot.files, 1)
        XCTAssertGreaterThanOrEqual(snapshot.bytes, 128 * 1024)
        XCTAssertNotNil(snapshot.newest)
    }

    func testSymlinksAreNeverFollowed() throws {
        let workspace = try makeWorkspace()
        let external = try workspace.directory("ExternalData")
        let externalFile = external.appendingPathComponent("huge.bin")
        try Data(repeating: 0x11, count: 4 * 1024 * 1024).write(to: externalFile)

        let target = try workspace.directory("Cache")
        try workspace.symlink("Cache/escape", to: external)

        let snapshot = BlockSizer.measure(target)

        XCTAssertEqual(snapshot.files, 0)
        XCTAssertLessThan(snapshot.bytes, 1_000_000)
    }

    func testHardlinksAreCountedOnce() throws {
        let workspace = try makeWorkspace()
        let directory = try workspace.directory("Linked")
        let original = try workspace.file("Linked/original.bin", bytes: 64 * 1024)
        let duplicate = directory.appendingPathComponent("duplicate.bin")
        try FileManager.default.linkItem(at: original, to: duplicate)

        let snapshot = BlockSizer.measure(directory)

        XCTAssertEqual(snapshot.files, 1)
    }

    func testMissingPathReturnsZero() {
        let snapshot = BlockSizer.measure(path: "/definitely/not/here/\(UUID().uuidString)")
        XCTAssertEqual(snapshot.bytes, 0)
        XCTAssertEqual(snapshot.files, 0)
    }

    func testByteFormatting() {
        XCTAssertEqual(ByteFormat.compact(0), "0 B")
        XCTAssertEqual(ByteFormat.compact(1_000_000_000), "1.0 GB")
        XCTAssertEqual(ByteFormat.compact(812_000_000), "812 MB")
        XCTAssertEqual(ByteFormat.precise(4_820_000_000), "4.82 GB")
    }
}

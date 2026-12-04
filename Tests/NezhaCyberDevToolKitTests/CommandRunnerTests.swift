import Foundation
import XCTest
@testable import NezhaCyberDevToolKit

final class CommandRunnerTests: XCTestCase {
    func testCapturesStandardOutput() {
        let result = CommandRunner.run(
            executable: URL(fileURLWithPath: "/bin/echo"),
            arguments: ["hello"],
            timeout: 2
        )

        XCTAssertTrue(result.succeeded)
        XCTAssertEqual(result.stdout.trimmingCharacters(in: .whitespacesAndNewlines), "hello")
        XCTAssertFalse(result.timedOut)
    }

    func testReportsNonZeroExit() {
        let result = CommandRunner.run(
            executable: URL(fileURLWithPath: "/bin/sh"),
            arguments: ["-c", "exit 7"],
            timeout: 2
        )

        XCTAssertEqual(result.status, 7)
        XCTAssertFalse(result.succeeded)
    }

    func testTimeoutTerminatesAndReports() {
        let start = Date()
        let result = CommandRunner.run(
            executable: URL(fileURLWithPath: "/bin/sleep"),
            arguments: ["5"],
            timeout: 0.25
        )
        let elapsed = Date().timeIntervalSince(start)

        XCTAssertTrue(result.timedOut)
        XCTAssertEqual(result.status, -2)
        XCTAssertLessThan(elapsed, 2.5)
    }

    func testLargeOutputDoesNotDeadlock() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("nezhacyber-command-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let payload = directory.appendingPathComponent("payload.txt")
        try Data(repeating: 0x41, count: 256 * 1024).write(to: payload)

        let result = CommandRunner.run(
            executable: URL(fileURLWithPath: "/bin/cat"),
            arguments: [payload.path],
            timeout: 10
        )

        XCTAssertTrue(result.succeeded)
        XCTAssertGreaterThan(result.stdout.count, 200_000)
    }
}

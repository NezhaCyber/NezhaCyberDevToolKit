import XCTest
@testable import NezhaCyberDevToolKit

final class HardwareTelemetryTests: XCTestCase {
    // MARK: - Fan report contract

    /// `--smc-fan-probe` and the window share this JSON shape, so the decoder
    /// must keep working when the helper adds fields later.
    func testFanReportDecodesTheHelperPayload() throws {
        let json = """
        {"privileged":true,"fans":[{"index":0,"currentRPM":1297.0,"minRPM":1200.0,"maxRPM":5900.0}],"error":null}
        """
        let report = try JSONDecoder().decode(FanProbe.Report.self, from: Data(json.utf8))
        XCTAssertTrue(report.privileged)
        XCTAssertEqual(report.fans.count, 1)
        XCTAssertEqual(report.fans[0].currentRPM, 1297, accuracy: 0.001)
        XCTAssertEqual(report.fans[0].minRPM, 1200)
        XCTAssertNil(report.fans[0].targetRPM)
    }

    func testFanReportRoundTripsThroughTheProbeEncoder() throws {
        let report = FanProbe.Report(
            privileged: false,
            fans: [],
            error: "AppleSMC key reads need root on this macOS build; use the admin sample."
        )
        let data = try JSONEncoder().encode(report)
        let decoded = try JSONDecoder().decode(FanProbe.Report.self, from: data)
        XCTAssertEqual(decoded, report)
    }

    /// Whatever this machine exposes, the probe must either return fans or a
    /// human-readable reason — never an "available" fan list that is empty.
    func testFanProbeNeverReportsAnEmptyAvailableList() {
        let telemetry = FanProbe.read()
        if telemetry.available {
            XCTAssertFalse(telemetry.fans.isEmpty)
            XCTAssertNil(telemetry.reason)
        } else {
            XCTAssertFalse((telemetry.reason ?? "").isEmpty)
        }
    }

    // MARK: - Sampler

    func testSamplerReturnsPhysicalIdentityAndSaneSensors() async {
        let snapshot = await HardwareSampler().sample()

        XCTAssertFalse(snapshot.identity.chip.isEmpty)
        XCTAssertFalse(snapshot.identity.modelIdentifier.isEmpty)
        XCTAssertGreaterThan(snapshot.identity.logicalCores, 0)
        XCTAssertGreaterThan(snapshot.identity.memoryBytes, 0)
        XCTAssertGreaterThan(snapshot.memory.totalBytes, 0)
        XCTAssertGreaterThan(snapshot.uptime, 0)
        XCTAssertFalse(snapshot.loadAverage.isEmpty)

        for sensor in snapshot.temperatures {
            XCTAssertGreaterThan(sensor.celsius, 0, sensor.name)
            XCTAssertLessThan(sensor.celsius, 130, sensor.name)
        }
        XCTAssertEqual(snapshot.cpuTemperature, snapshot.temperatures.filter { $0.group == .cpu }.map(\.celsius).max())

        for core in snapshot.cores {
            XCTAssertGreaterThanOrEqual(core.usage, 0)
            XCTAssertLessThanOrEqual(core.usage, 1)
        }

        if let power = snapshot.power {
            XCTAssertGreaterThan(power.window, 0)
            XCTAssertGreaterThanOrEqual(power.totalWatts, 0)
            XCTAssertGreaterThanOrEqual(power.cpuWatts, 0)
        }
    }

    /// The first sample primes its baselines, so per-core load must already be
    /// measured instead of every core reporting 0%.
    func testFirstSamplePrimesPerCoreBaselines() async {
        let snapshot = await HardwareSampler().sample()
        XCTAssertEqual(snapshot.cores.count, snapshot.identity.logicalCores)
        XCTAssertTrue(snapshot.cores.contains { $0.usage > 0 }, "expected at least one busy core")
    }

    // MARK: - Formatting

    func testByteFormattingStaysDecimal() {
        XCTAssertEqual(ByteFormat.precise(8_590_000_000), "8.59 GB")
        XCTAssertEqual(ByteFormat.precise(0), "0 B")
    }
}

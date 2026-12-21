import Foundation
import XCTest

@testable import MacinityMonitoring

final class WiFiHistoryTests: XCTestCase {
  private var calendar: Calendar {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    return c
  }
  private let t0 = Date(timeIntervalSince1970: 1_800_000_000)
  private var now: Date { t0.addingTimeInterval(3600 * 5) }

  private func s(_ i: Int, _ rssi: Int? = -55, connected: Bool = true, ap: String? = "a", net: String? = "n")
    -> WiFiSample
  {
    WiFiSample(
      at: t0.addingTimeInterval(Double(i) * 60), connected: connected, rssi: connected ? rssi : nil,
      rateMbps: connected ? 300 : nil, channel: 36, networkKey: connected ? net : nil,
      accessPointKey: connected ? ap : nil)
  }
  private func summary(_ samples: [WiFiSample]) -> WiFiHistorySummary {
    WiFiHistoryAnalysis.summarize(samples, now: now, calendar: calendar)
  }

  func testSteadyConnectionReportsNoProblems() {
    let result = summary((0..<20).map { s($0) })
    XCTAssertEqual(result.drops, 0)
    XCTAssertEqual(result.roams, 0)
    XCTAssertEqual(result.medianRSSI, -55)
    XCTAssertEqual(WiFiHistoryAnalysis.notes(result).map(\.id), ["history.clear"])
  }

  func testDropsAreCountedButRecordingGapsAreNot() {
    let dropped = summary((0..<20).map { s($0, connected: ![5, 9, 13].contains($0)) })
    XCTAssertEqual(dropped.drops, 3)
    XCTAssertTrue(WiFiHistoryAnalysis.notes(dropped).contains { $0.id == "history.drops" })
    let gap = summary([s(0), s(1), s(30, connected: false), s(31, connected: false)] + (32..<42).map { s($0) })
    XCTAssertEqual(gap.drops, 0)
  }

  func testRoamNeedsSameNetworkAndDifferentAccessPoint() {
    XCTAssertEqual(summary((0..<12).map { s($0, ap: $0 % 2 == 0 ? "a" : "b") }).roams, 11)
    XCTAssertEqual(
      summary((0..<12).map { s($0, ap: $0 % 2 == 0 ? "a" : "b", net: $0 % 2 == 0 ? "x" : "y") }).roams, 0)
  }

  func testWeakShareAndSeverity() {
    let result = summary((0..<20).map { s($0, $0 < 12 ? -80 : -50) })
    XCTAssertEqual(try XCTUnwrap(result.weakFraction), 0.6, accuracy: 1e-9)
    XCTAssertEqual(result.minimumRSSI, -80)
    XCTAssertEqual(WiFiHistoryAnalysis.notes(result).first { $0.id == "history.weak" }?.severity, .warning)
  }

  func testTooLittleDataSaysSoAndOldSamplesAreIgnored() {
    XCTAssertEqual(
      WiFiHistoryAnalysis.notes(summary((0..<3).map { s($0) })).map(\.id), ["history.insufficient"])
    let old = WiFiSample(at: t0.addingTimeInterval(-90_000), connected: true, rssi: -90)
    XCTAssertEqual(summary([old] + (0..<12).map { s($0) }).sampleCount, 12)
    XCTAssertEqual(summary([]).connectedFraction, 0)
  }

  func testSamplesStoreHashesNotNames() {
    let reading = WiFiReading(
      interface: "en0", ssid: "Home", bssid: "aa:bb", rssi: -60, noise: -90, channel: 6,
      band: "2.4 GHz", widthMHz: 20, transmitMbps: 100)
    let sample = WiFiSample.make(from: reading, at: t0)
    XCTAssertTrue(sample.connected)
    XCTAssertEqual(sample.snr, 30)
    XCTAssertNotEqual(sample.networkKey, "Home")
    XCTAssertEqual(sample.networkKey, WiFiSample.make(from: reading, at: t0).networkKey)
    XCTAssertFalse(WiFiSample.make(from: nil, at: t0).connected)
  }

  func testStorePersistsBoundsAndPreservesCorruptFiles() async throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("wh-\(UUID()).json")
    defer { try? FileManager.default.removeItem(at: url) }
    let store = WiFiHistoryStore(url: url)
    _ = try await store.append(s(0))
    let tooSoon = try await store.append(WiFiSample(at: t0.addingTimeInterval(30), connected: true, rssi: -50))
    XCTAssertEqual(tooSoon.count, 1)
    _ = try await store.append(s(1))
    let all = try await store.read(now: t0.addingTimeInterval(120))
    XCTAssertEqual(all.count, 2)
    let reloaded = try await WiFiHistoryStore(url: url).read(now: t0.addingTimeInterval(120))
    XCTAssertEqual(reloaded, all)
    do {
      _ = try await store.append(WiFiSample(at: t0.addingTimeInterval(500), connected: true, rssi: 50))
      XCTFail("invalid sample accepted")
    } catch {}
    let expired = try await store.read(now: t0.addingTimeInterval(8 * 86_400))
    XCTAssertTrue(expired.isEmpty)

    try "not json".write(to: url, atomically: true, encoding: .utf8)
    let corrupt = WiFiHistoryStore(url: url)
    do {
      _ = try await corrupt.append(s(10))
      XCTFail("corrupt archive overwritten")
    } catch {}
    XCTAssertEqual(try String(contentsOf: url, encoding: .utf8), "not json")
  }
}

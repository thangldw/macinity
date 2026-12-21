import Foundation
import XCTest

@testable import MacinityMonitoring

final class SlownessHistoryTests: XCTestCase {
  private var calendar: Calendar {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    return c
  }
  private let t0 = Date(timeIntervalSince1970: 1_800_000_000)
  private var now: Date { t0.addingTimeInterval(86_400) }

  private func sample(
    _ minute: Int, cpu: Double = 20, pressure: String = "normal", thermal: String = "nominal",
    top: [SlowProcess] = []
  ) -> SlowSample {
    SlowSample(
      at: t0.addingTimeInterval(Double(minute) * 60), cpu: cpu, pressure: pressure,
      thermal: thermal, top: top)
  }
  private func analyze(_ samples: [SlowSample], ignoring: Set<String> = []) -> SlownessReport {
    SlownessAnalysis.analyze(samples, now: now, ignoring: ignoring, calendar: calendar)
  }

  func testCalmAndTooLittleData() {
    XCTAssertEqual(
      SlownessAnalysis.notes(analyze((0..<30).map { sample($0) })).map(\.id), ["slow.none"])
    XCTAssertEqual(
      SlownessAnalysis.notes(analyze((0..<5).map { sample($0) })).map(\.id), ["slow.insufficient"])
  }

  func testRecurringBackgroundJobIsNamedAndExplained() {
    var samples: [SlowSample] = []
    for hour in 0..<4 {
      for minute in 0..<5 {
        samples.append(
          sample(
            hour * 60 + minute, cpu: 95,
            top: [
              SlowProcess(name: "mds_stores", cpu: 60, residentMB: 300),
              SlowProcess(name: "Safari", cpu: 15, residentMB: 900),
            ]))
      }
    }
    samples += (0..<30).map { sample(300 + $0) }
    let report = analyze(samples)
    XCTAssertEqual(report.cpuSlow, 20)
    let spotlight = try! XCTUnwrap(report.causes.first { $0.name == "mds_stores" })
    XCTAssertTrue(spotlight.recurring)
    XCTAssertEqual(spotlight.distinctHours, 4)
    XCTAssertNotNil(spotlight.explanation)
    XCTAssertTrue(
      SlownessAnalysis.notes(report).contains {
        $0.id == "slow.cause.cpu:mds_stores" && $0.severity == .warning
      })
    XCTAssertFalse(analyze(samples, ignoring: ["mds_stores"]).causes.contains { $0.name == "mds_stores" })
  }

  func testOneOffSpikeIsNotBlamed() {
    let samples = (0..<30).map {
      $0 == 3
        ? sample($0, cpu: 99, top: [SlowProcess(name: "X", cpu: 90, residentMB: 1)]) : sample($0)
    }
    let report = analyze(samples)
    XCTAssertEqual(report.slowSamples, 1)
    XCTAssertTrue(report.causes.isEmpty)
  }

  func testMemoryPressureBlamesLargestResidentNotBusiest() {
    let top = [
      SlowProcess(name: "Docker", cpu: 12, residentMB: 6000),
      SlowProcess(name: "Chrome", cpu: 30, residentMB: 3000),
      SlowProcess(name: "tiny", cpu: 11, residentMB: 10),
    ]
    let report = analyze((0..<25).map { sample($0, pressure: "warning", top: top) })
    XCTAssertTrue(report.causes.contains { $0.kind == .memory && $0.name == "Docker" })
    XCTAssertFalse(report.causes.contains { $0.kind == .memory && $0.name == "tiny" })
  }

  func testHeatIsReportedAsACause() {
    let report = analyze(
      (0..<25).map {
        sample($0, thermal: "serious", top: [SlowProcess(name: "kernel_task", cpu: 50, residentMB: 10)])
      })
    XCTAssertTrue(SlownessAnalysis.notes(report).contains { $0.id == "slow.thermal" })
  }

  func testSameNamedHelpersAreMergedAndOwnAppIgnored() {
    let raw = [
      SlowProcess(name: "Chrome", cpu: 6, residentMB: 400),
      SlowProcess(name: "Chrome", cpu: 7, residentMB: 500),
      SlowProcess(name: "A", cpu: 50, residentMB: 10), SlowProcess(name: "B", cpu: 40, residentMB: 20),
      SlowProcess(name: "C", cpu: 30, residentMB: 30), SlowProcess(name: "D", cpu: 20, residentMB: 40),
      SlowProcess(name: "Macinity", cpu: 90, residentMB: 1),
    ]
    XCTAssertEqual(
      SlownessAnalysis.topProcesses(raw, memoryPressure: false, ignoring: ["Macinity"]).map(\.name),
      ["A", "B", "C"])
    let merged = SlownessAnalysis.topProcesses(
      [raw[0], raw[1]], memoryPressure: false)
    XCTAssertEqual(merged.first?.cpu, 13)
    XCTAssertEqual(merged.first?.residentMB, 900)
  }

  func testStorePersistsRejectsInvalidAndPreservesCorruptFiles() async throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("sl-\(UUID()).json")
    defer { try? FileManager.default.removeItem(at: url) }
    let store = SlownessStore(url: url)
    _ = try await store.append(sample(0, top: [SlowProcess(name: "A", cpu: 50, residentMB: 5)]))
    let tooSoon = try await store.append(sample(0))
    XCTAssertEqual(tooSoon.count, 1)
    _ = try await store.append(sample(2))
    let all = try await store.read(now: t0.addingTimeInterval(300))
    XCTAssertEqual(all.count, 2)
    let reloaded = try await SlownessStore(url: url).read(now: t0.addingTimeInterval(300))
    XCTAssertEqual(reloaded, all)
    do {
      _ = try await store.append(
        SlowSample(at: t0.addingTimeInterval(1000), cpu: 10, pressure: "bad", thermal: nil, top: []))
      XCTFail("invalid sample accepted")
    } catch {}
    try "junk".write(to: url, atomically: true, encoding: .utf8)
    do {
      _ = try await SlownessStore(url: url).append(sample(9))
      XCTFail("corrupt archive overwritten")
    } catch {}
    XCTAssertEqual(try String(contentsOf: url, encoding: .utf8), "junk")
  }
}

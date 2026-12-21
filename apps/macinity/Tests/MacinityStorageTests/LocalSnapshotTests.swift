import Foundation
import XCTest

@testable import MacinityStorage

final class LocalSnapshotTests: XCTestCase {
  private var calendar: Calendar {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    return c
  }

  func testParserReadsDatesDedupesAndIgnoresNoise() {
    let output = """
      Snapshot dates for all disks:
      2026-12-20-101530
      2026-12-20-111602
      2026-12-20-101530
      bogus 2026-13-40-999999
      com.apple.TimeMachine.2026-12-21-090000.local
      """
    let snapshots = LocalSnapshotParser.parse(output, calendar: calendar)
    XCTAssertEqual(snapshots.count, 3)
    XCTAssertEqual(
      snapshots.first?.date,
      calendar.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 10, minute: 15, second: 30)))
    XCTAssertEqual(snapshots.map(\.date), snapshots.map(\.date).sorted())
    XCTAssertTrue(LocalSnapshotParser.parse("Snapshot dates for disk /:\n", calendar: calendar).isEmpty)
  }

  func testPurgeableIsNeverNegative() {
    XCTAssertEqual(DiskGuardian.purgeable(important: 50, available: 20), 30)
    XCTAssertEqual(DiskGuardian.purgeable(important: 10, available: 20), 0)
    XCTAssertEqual(DiskGuardian.purgeable(important: 10, available: nil), 0)
  }

  func testSnapshotsGetACautiousRecommendationWithoutInventedSize() {
    let snapshots = LocalSnapshotParser.parse("2026-12-20-101530", calendar: calendar)
    let report = GuardianReport(
      freeBytes: 10, totalBytes: 100, cloudMirrors: [], reclaimableBytes: 0, trashBytes: 0,
      generatedAt: Date(), purgeableBytes: 0, localSnapshots: snapshots)
    let items = GuardianAdvisor.recommendations(for: report)
    XCTAssertEqual(items.map(\.id), ["local-snapshots"])
    XCTAssertEqual(items.first?.bytes, 0)
    XCTAssertTrue(items.first?.detail.contains("điểm khôi phục") ?? false)
    XCTAssertTrue(LocalSnapshotReader.thinCommand.hasPrefix("sudo tmutil thinlocalsnapshots /"))
  }
}

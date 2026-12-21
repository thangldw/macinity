import Foundation
import XCTest

@testable import MacinityStorage

final class DiskGuardianTests: XCTestCase {
  private let gib: Int64 = 1_073_741_824

  func testPressureThresholds() {
    XCTAssertEqual(DiskPressure.evaluate(freeBytes: 120 * gib, totalBytes: 460 * gib), .healthy)
    XCTAssertEqual(DiskPressure.evaluate(freeBytes: 15 * gib, totalBytes: 460 * gib), .low)
    XCTAssertEqual(DiskPressure.evaluate(freeBytes: 3 * gib, totalBytes: 460 * gib), .critical)
    XCTAssertEqual(DiskPressure.evaluate(freeBytes: 120_000_000, totalBytes: 460 * gib), .critical)
    // A large disk is judged by percentage as well as by absolute space.
    XCTAssertEqual(DiskPressure.evaluate(freeBytes: 30 * gib, totalBytes: 512 * gib), .healthy)
    XCTAssertEqual(DiskPressure.evaluate(freeBytes: 60 * gib, totalBytes: 2048 * gib), .low)
    XCTAssertEqual(DiskPressure.evaluate(freeBytes: 40 * gib, totalBytes: 2048 * gib), .critical)
    XCTAssertEqual(DiskPressure.evaluate(freeBytes: 0, totalBytes: 0), .healthy)
  }

  func testProviderDetectionIgnoresUnknownFolders() {
    XCTAssertEqual(CloudProvider.detect(folderName: "GoogleDrive-someone@example.com"), .googleDrive)
    XCTAssertEqual(CloudProvider.detect(folderName: "OneDrive-Personal"), .oneDrive)
    XCTAssertEqual(CloudProvider.detect(folderName: "Dropbox"), .dropbox)
    XCTAssertEqual(CloudProvider.detect(folderName: "Box-Box"), .box)
    XCTAssertNil(CloudProvider.detect(folderName: "MacDroid-Xiaomi23043RP34G"))
  }

  func testDetectorFindsOnlyMaterializedMirrorsAboveThreshold() throws {
    let manager = FileManager.default
    let home = manager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? manager.removeItem(at: home) }
    let drive = home.appendingPathComponent("Library/CloudStorage/GoogleDrive-a@b.c/My Drive")
    let phone = home.appendingPathComponent("Library/CloudStorage/MacDroid-Phone")
    try manager.createDirectory(at: drive, withIntermediateDirectories: true)
    try manager.createDirectory(at: phone, withIntermediateDirectories: true)
    try Data(count: 256 * 1024).write(to: drive.appendingPathComponent("big.bin"))
    try Data(count: 256 * 1024).write(to: phone.appendingPathComponent("never-scanned.bin"))

    let detector = CloudMirrorDetector(homeURL: home)
    XCTAssertEqual(detector.roots().map(\.provider), [.googleDrive])
    XCTAssertEqual(detector.scan(minimumBytes: 1_000_000).count, 0)
    let found = detector.scan(minimumBytes: 100_000)
    XCTAssertEqual(found.count, 1)
    XCTAssertEqual(found.first?.provider, .googleDrive)
    XCTAssertGreaterThanOrEqual(found.first?.localBytes ?? 0, 256 * 1024)
  }

  func testAdvisorOrdersByBytesAndSkipsEmptySteps() {
    let mirror = CloudMirrorFinding(
      provider: .googleDrive, url: URL(fileURLWithPath: "/tmp/drive"), localBytes: 200 * gib)
    let report = GuardianReport(
      freeBytes: 2 * gib, totalBytes: 460 * gib, cloudMirrors: [mirror],
      reclaimableBytes: 10 * gib, trashBytes: 0, generatedAt: Date())
    let steps = GuardianAdvisor.recommendations(for: report)
    XCTAssertEqual(steps.map(\.id), ["cloud:/tmp/drive", "quick-clean"])
    XCTAssertEqual(report.pressure, .critical)

    let clean = GuardianReport(
      freeBytes: 200 * gib, totalBytes: 460 * gib, cloudMirrors: [], reclaimableBytes: 0,
      trashBytes: 0, generatedAt: Date())
    XCTAssertTrue(GuardianAdvisor.recommendations(for: clean).isEmpty)
  }
}

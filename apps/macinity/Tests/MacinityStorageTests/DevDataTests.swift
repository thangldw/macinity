import Foundation
import XCTest

@testable import MacinityStorage

final class DevDataTests: XCTestCase {
  func testNewAIAndDevTargetsAreRegisteredAndModelsNeedReview() {
    let ids = CleaningTarget.defaults.map(\.id)
    XCTAssertEqual(Set(ids).count, ids.count)
    for id in ["ollama-models", "lmstudio-models", "gradle-caches", "go-mod-cache", "pnpm-store", "bun-cache"] {
      XCTAssertTrue(ids.contains(id), id)
    }
    let review = CleaningTarget.defaults.filter {
      ["ollama-models", "lmstudio-models", "gradle-caches", "pnpm-store"].contains($0.id)
    }
    XCTAssertTrue(review.allSatisfy { $0.confidence == .review && !$0.isSelectedByDefault })
  }

  func testContainerVMDisksAreNeverCleaningTargets() {
    XCTAssertFalse(
      CleaningTarget.defaults.contains {
        $0.relativePath.hasPrefix(".colima") || $0.relativePath.contains("com.docker.docker")
      })
  }

  func testDetectorFindsVMDataAboveThresholdOnly() throws {
    let home = FileManager.default.temporaryDirectory.appendingPathComponent("home-\(UUID())")
    defer { try? FileManager.default.removeItem(at: home) }
    let lima = home.appendingPathComponent(".colima/_lima", isDirectory: true)
    try FileManager.default.createDirectory(at: lima, withIntermediateDirectories: true)
    try Data(count: 3_000_000).write(to: lima.appendingPathComponent("disk"))
    let found = DevVMDetector(homeURL: home).scan(minimumBytes: 1_000_000)
    XCTAssertEqual(found.map(\.name), ["Colima"])
    XCTAssertGreaterThanOrEqual(found.first?.bytes ?? 0, 3_000_000)
    XCTAssertTrue(DevVMDetector(homeURL: home).scan(minimumBytes: 1 << 30).isEmpty)
    XCTAssertTrue(DevVMDetector(homeURL: home.appendingPathComponent("none")).scan().isEmpty)
  }

  func testVMRecommendationOffersACommandNotADelete() {
    let vm = DevVMFinding(
      name: "Colima", url: URL(fileURLWithPath: "/x"), bytes: 5 << 30,
      command: "docker system prune -a --volumes", note: "n")
    let report = GuardianReport(
      freeBytes: 1, totalBytes: 100, cloudMirrors: [], reclaimableBytes: 10, trashBytes: 0,
      generatedAt: Date(), devVMs: [vm])
    let items = GuardianAdvisor.recommendations(for: report)
    XCTAssertEqual(items.map(\.id), ["devvm:Colima", "quick-clean"])
    XCTAssertEqual(items.first?.action, .devVM(vm))
  }
}

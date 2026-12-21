import Foundation
import XCTest

@testable import MacinityStorage

final class DryRunAndReportTests: XCTestCase {
  private let fm = FileManager.default
  private var target: CleaningTarget { CleaningTarget.defaults.first { $0.id == "npm-cache" }! }

  private func makeHome() throws -> URL {
    let home = fm.temporaryDirectory.appendingPathComponent("home-\(UUID())").resolvingSymlinksInPath()
    let dir = home.appendingPathComponent(".npm/_cacache", isDirectory: true)
    try fm.createDirectory(at: dir.appendingPathComponent("content"), withIntermediateDirectories: true)
    try Data(count: 200_000).write(to: dir.appendingPathComponent("content/a"))
    try Data(count: 50_000).write(to: dir.appendingPathComponent("index"))
    try Data(count: 9_000).write(to: dir.appendingPathComponent("tmp"))
    return home
  }
  private func listing(_ home: URL) -> [String] {
    (fm.enumerator(atPath: home.path)?.allObjects as? [String] ?? []).sorted()
  }

  func testPreviewChangesNothingAndMatchesWhatCleanRemoves() throws {
    let home = try makeHome()
    defer { try? fm.removeItem(at: home) }
    let service = CleanerService(homeURL: home, removalMethod: .permanentForTesting)
    let before = listing(home)
    let preview = service.preview(target: target)
    XCTAssertEqual(listing(home), before, "dry run must not touch the disk")
    XCTAssertEqual(preview.items.count, 3)
    XCTAssertEqual(preview.items.first?.name, "content")
    XCTAssertEqual(preview.items.map(\.bytes), preview.items.map(\.bytes).sorted(by: >))

    let result = service.clean(target: target)
    XCTAssertEqual(result.removedItems, preview.items.count)
    let remaining = Set(
      (try? fm.contentsOfDirectory(atPath: home.appendingPathComponent(".npm/_cacache").path)) ?? [])
    XCTAssertTrue(remaining.isDisjoint(with: Set(preview.items.map(\.name))))
    XCTAssertEqual(Double(result.affectedBytes), Double(preview.totalBytes), accuracy: 32_768)
    XCTAssertTrue(service.preview(target: target).items.isEmpty)
  }

  func testPreviewSaysWhetherItemsAreRecoverable() throws {
    let home = try makeHome()
    defer { try? fm.removeItem(at: home) }
    try fm.createDirectory(at: home.appendingPathComponent(".Trash"), withIntermediateDirectories: true)
    let service = CleanerService(homeURL: home, removalMethod: .trash)
    XCTAssertFalse(service.preview(target: target).permanent)
    XCTAssertTrue(service.preview(target: CleaningTarget.defaults.first { $0.id == "trash" }!).permanent)
  }

  func testPreviewRejectsPathsOutsideHome() throws {
    let home = try makeHome()
    defer { try? fm.removeItem(at: home) }
    let bad = CleaningTarget(
      id: "x", name: "x", detail: "", relativePath: "../../etc", symbol: "x", isSelectedByDefault: false)
    let preview = CleanerService(homeURL: home).preview(target: bad)
    XCTAssertTrue(preview.items.isEmpty)
    XCTAssertFalse(preview.issues.isEmpty)
  }

  func testReportsNeverContainHomePathOrCloudAccount() throws {
    let home = try makeHome()
    defer { try? fm.removeItem(at: home) }
    let service = CleanerService(homeURL: home, removalMethod: .trash)
    let markdown = ReportText.cleanupMarkdown(
      [service.preview(target: target)], generatedAt: Date(), home: home)
    XCTAssertFalse(markdown.contains(home.path))
    XCTAssertTrue(markdown.contains("Nothing was moved or deleted."))

    XCTAssertEqual(
      ReportText.redact("see \(home.path)/Library/x and \(home.path)", home: home), "see ~/Library/x and ~")
    let mirror = CloudMirrorFinding(
      provider: .googleDrive,
      url: home.appendingPathComponent("Library/CloudStorage/GoogleDrive-jane.doe@example.com"),
      localBytes: 5 << 30)
    let report = GuardianReport(
      freeBytes: 10 << 30, totalBytes: 460 << 30, cloudMirrors: [mirror], reclaimableBytes: 1 << 30,
      trashBytes: 0, generatedAt: Date())
    let text = ReportText.guardianMarkdown(report, home: home)
    XCTAssertFalse(text.contains("jane"))
    XCTAssertFalse(text.contains("example.com"))
    XCTAssertFalse(text.contains(home.path))
    XCTAssertTrue(text.contains("GoogleDrive-<account>"))
  }
}

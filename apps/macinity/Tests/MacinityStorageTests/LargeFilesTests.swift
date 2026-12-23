import Foundation
import XCTest

@testable import MacinityStorage

final class LargeFilesTests: XCTestCase {
  private let now = Date(timeIntervalSince1970: 1_800_000_000)
  private func file(_ name: String = "a.bin", mb: Int64 = 200, modifiedDaysAgo: Double? = nil, openedDaysAgo: Double? = nil) -> LargeFile {
    LargeFile(
      url: URL(fileURLWithPath: "/tmp/\(name)"), bytes: mb * 1_048_576,
      modifiedAt: modifiedDaysAgo.map { now.addingTimeInterval(-$0 * 86_400) },
      lastOpenedAt: openedDaysAgo.map { now.addingTimeInterval(-$0 * 86_400) })
  }

  func testSizeThreshold() {
    let criteria = LargeFileCriteria(minimumBytes: 100 * 1_048_576, unusedForDays: 0)
    XCTAssertTrue(LargeFileFinder.matches(file(mb: 100), criteria, now: now))
    XCTAssertFalse(LargeFileFinder.matches(file(mb: 99), criteria, now: now))
  }

  func testAgeUsesMostRecentOfOpenedAndModified() {
    let criteria = LargeFileCriteria(minimumBytes: 1, unusedForDays: 90)
    XCTAssertTrue(LargeFileFinder.matches(file(modifiedDaysAgo: 200, openedDaysAgo: 120), criteria, now: now))
    // Opened recently even though modified long ago: still in use.
    XCTAssertFalse(LargeFileFinder.matches(file(modifiedDaysAgo: 400, openedDaysAgo: 5), criteria, now: now))
  }

  func testFileWithoutDatesIsNeverCalledOld() {
    let criteria = LargeFileCriteria(minimumBytes: 1, unusedForDays: 30)
    XCTAssertFalse(LargeFileFinder.matches(file(), criteria, now: now))
  }

  func testScanFindsOnlyLargeRegularFilesSortedBySize() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("large-\(UUID())")
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    try Data(count: 3 * 1_048_576).write(to: root.appendingPathComponent("big.bin"))
    try Data(count: 2 * 1_048_576).write(to: root.appendingPathComponent("mid.bin"))
    try Data(count: 1_024).write(to: root.appendingPathComponent("small.bin"))
    try Data(count: 5 * 1_048_576).write(to: root.appendingPathComponent(".hidden.bin"))
    try FileManager.default.createSymbolicLink(
      at: root.appendingPathComponent("link.bin"), withDestinationURL: root.appendingPathComponent("big.bin"))
    let result = LargeFileFinder().scan(
      root: root, criteria: LargeFileCriteria(minimumBytes: 1_048_576, unusedForDays: 0))
    XCTAssertEqual(result.files.map { $0.url.lastPathComponent }, ["big.bin", "mid.bin"])
    XCTAssertFalse(result.truncated)
  }

  func testCancellationMarksResultIncomplete() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("large-\(UUID())")
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    try Data(count: 2_000_000).write(to: root.appendingPathComponent("x.bin"))
    let result = LargeFileFinder().scan(
      root: root, criteria: LargeFileCriteria(minimumBytes: 1, unusedForDays: 0), isCancelled: { true })
    XCTAssertTrue(result.truncated)
  }

  func testTrashOnlyTouchesFilesInsideTheChosenRoot() throws {
    let base = FileManager.default.temporaryDirectory.appendingPathComponent("large-\(UUID())")
    let root = base.appendingPathComponent("root")
    let outside = base.appendingPathComponent("outside")
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    try FileManager.default.createDirectory(at: outside, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: base) }
    let inside = root.appendingPathComponent("in.bin")
    let foreign = outside.appendingPathComponent("out.bin")
    try Data(count: 10).write(to: inside)
    try Data(count: 10).write(to: foreign)
    let items = [
      LargeFile(url: inside, bytes: 10, modifiedAt: nil, lastOpenedAt: nil),
      LargeFile(url: foreign, bytes: 10, modifiedAt: nil, lastOpenedAt: nil),
    ]
    let result = LargeFileFinder().moveToTrash(files: items, within: root)
    XCTAssertEqual(result.movedCount, 1)
    XCTAssertEqual(result.errors.count, 1)
    XCTAssertFalse(FileManager.default.fileExists(atPath: inside.path))
    XCTAssertTrue(FileManager.default.fileExists(atPath: foreign.path))
    for move in result.moves { try? FileManager.default.removeItem(atPath: move.trashPath) }
  }
}

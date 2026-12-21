import Foundation
import XCTest

@testable import MacinityStorage

final class MacinityStorageTests: XCTestCase {
  func testCleanerBlocksPathsOutsideHome() throws {
    let home = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let service = CleanerService(homeURL: home, removalMethod: .permanentForTesting)
    let target = CleaningTarget(
      id: "escape", name: "Escape", detail: "", relativePath: "../../etc", symbol: "folder",
      isSelectedByDefault: false)

    XCTAssertThrowsError(try service.url(for: target)) { error in
      XCTAssertTrue(error is CleanerError)
    }
  }

  func testDefaultTargetsNeverSelectDangerousItems() {
    XCTAssertFalse(
      CleaningTarget.defaults.contains {
        $0.isSelectedByDefault && $0.confidence == .dangerous
      })
  }

  func testPurgeOnlyDeletesRecordedItemsInsideTrash() throws {
    let manager = FileManager.default
    let home = manager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? manager.removeItem(at: home) }
    let trash = home.appendingPathComponent(".Trash")
    try manager.createDirectory(at: trash, withIntermediateDirectories: true)
    let recorded = trash.appendingPathComponent("recorded.bin")
    let unrelated = trash.appendingPathComponent("unrelated.bin")
    let outside = home.appendingPathComponent("outside.bin")
    try Data(count: 4096).write(to: recorded)
    try Data(count: 4096).write(to: unrelated)
    try Data(count: 4096).write(to: outside)

    let service = CleanerService(homeURL: home)
    let moves = [
      TrashMoveRecord(originalPath: "/x/recorded", trashPath: recorded.path, bytes: 4096),
      TrashMoveRecord(originalPath: "/x/outside", trashPath: outside.path, bytes: 4096),
    ]
    let outcome = service.purge(moves: moves)

    XCTAssertFalse(manager.fileExists(atPath: recorded.path))
    XCTAssertTrue(manager.fileExists(atPath: unrelated.path), "Unrelated Trash items are kept")
    XCTAssertTrue(manager.fileExists(atPath: outside.path), "Paths outside ~/.Trash are refused")
    XCTAssertEqual(outcome.purged.count, 1)
    XCTAssertEqual(outcome.errors.count, 1)
    XCTAssertGreaterThan(outcome.freedBytes, 0)
  }

  func testPurgeTreatsAlreadyEmptiedTrashAsDone() throws {
    let manager = FileManager.default
    let home = manager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? manager.removeItem(at: home) }
    try manager.createDirectory(
      at: home.appendingPathComponent(".Trash"), withIntermediateDirectories: true)
    let gone = home.appendingPathComponent(".Trash/gone.bin")

    let outcome = CleanerService(homeURL: home).purge(
      moves: [TrashMoveRecord(originalPath: "/x/gone", trashPath: gone.path, bytes: 10)])

    XCTAssertEqual(outcome.purged.count, 1)
    XCTAssertTrue(outcome.errors.isEmpty)
    XCTAssertEqual(outcome.freedBytes, 0)
  }

  func testDefaultTargetsHaveUniqueIDs() {
    let ids = CleaningTarget.defaults.map(\.id)
    XCTAssertEqual(ids.count, Set(ids).count)
  }

  func testWithoutNestedDropsFoldersInsideOtherTargets() {
    let all = CleaningTarget.defaults
    let kept = Set(CleaningTarget.withoutNested(all).map(\.id))
    XCTAssertTrue(kept.contains("user-caches"))
    XCTAssertFalse(kept.contains("pip-cache"), "pip cache lives inside Library/Caches")
    XCTAssertFalse(kept.contains("yarn-cache"))
    XCTAssertTrue(kept.contains("uv-cache"), ".cache/uv is not inside Library/Caches")
  }

  func testLeftoverMatchingDoesNotUseSubstringMatches() {
    XCTAssertTrue(
      ApplicationScanner.matchesLeftoverName("com.example.note", applicationName: "Note"))
    XCTAssertFalse(
      ApplicationScanner.matchesLeftoverName(
        "com.example.noteworthy", applicationName: "Note"))
  }

  func testUndoRestoresWithoutOverwriting() throws {
    let manager = FileManager.default
    let root = manager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? manager.removeItem(at: root) }
    let original = root.appendingPathComponent("Original/sample.txt")
    let trashed = root.appendingPathComponent("Trash/sample.txt")
    try manager.createDirectory(
      at: trashed.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Data("recoverable".utf8).write(to: trashed)

    let store = HistoryStore(
      directory: root.appendingPathComponent("Store"),
      recoveryAdapter: UnifiedRecoveryAdapter(
        allowedTrashRoots: [trashed.deletingLastPathComponent()],
        allowedDestinationRoots: [original.deletingLastPathComponent()]))
    store.record(
      action: "Test", paths: [original.path], bytes: 11, recoverable: true,
      note: "Undo test",
      moves: [TrashMoveRecord(originalPath: original.path, trashPath: trashed.path, bytes: 11)])
    let entry = try XCTUnwrap(store.load().first)

    let result = store.restore(entryID: entry.id)

    XCTAssertEqual(result.restoredCount, 1)
    XCTAssertTrue(result.errors.isEmpty)
    XCTAssertTrue(manager.fileExists(atPath: original.path))
    XCTAssertFalse(manager.fileExists(atPath: trashed.path))
  }
}

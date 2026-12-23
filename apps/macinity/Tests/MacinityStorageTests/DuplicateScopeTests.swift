import Foundation
import XCTest

@testable import MacinityStorage

final class DuplicateScopeTests: XCTestCase {
  private func tempRoot() throws -> URL {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    return root
  }

  func testHiddenFoldersAreNotOfferedAsDuplicates() throws {
    let root = try tempRoot()
    defer { try? FileManager.default.removeItem(at: root) }
    let hidden = root.appendingPathComponent(".tool")
    try FileManager.default.createDirectory(at: hidden, withIntermediateDirectories: true)
    let data = Data(repeating: 7, count: 4_096)
    for url in [root.appendingPathComponent("a.bin"), root.appendingPathComponent("b.bin"), hidden.appendingPathComponent("c.bin")] {
      try data.write(to: url)
    }
    let names = try DuplicateScanner().scan(rootURL: root, minimumBytes: 1).groups
      .flatMap(\.files).map { $0.url.lastPathComponent }.sorted()
    XCTAssertEqual(names, ["a.bin", "b.bin"])
  }

  @MainActor func testStopReachesTheRunningScan() async throws {
    let root = try tempRoot()
    defer { try? FileManager.default.removeItem(at: root) }
    // Same size, so every file has to be hashed; enough of them that the scan cannot finish first.
    for index in 0..<3_000 {
      var data = Data(repeating: 1, count: 1_048_576 / 256)
      data[0] = UInt8(index % 251)
      let file = root.appendingPathComponent("\(index).bin")
      FileManager.default.createFile(atPath: file.path, contents: data)
      truncate(file.path, 1_048_576)
    }
    let model = DuplicateViewModel()
    model.folder = ScanFolder(root)
    model.scan()
    try await Task.sleep(nanoseconds: 30_000_000)
    model.cancel()
    for _ in 0..<300 where model.isWorking { try await Task.sleep(nanoseconds: 10_000_000) }
    XCTAssertFalse(model.isWorking)
    XCTAssertNil(model.snapshot, "a stopped scan must not publish results")
  }

  @MainActor func testChangingFolderClearsOldResults() {
    let model = DuplicateViewModel()
    model.selectedPaths = ["/old"]
    model.folder = .downloads
    XCTAssertEqual(model.rootURL.path, ScanFolder.downloads.url.path)
    XCTAssertTrue(model.selectedPaths.isEmpty)
  }
}

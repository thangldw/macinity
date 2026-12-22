import Foundation
import XCTest

@testable import MacinityStorage

final class CloudEvictionTests: XCTestCase {
  private static func item(
    _ name: String = "a.txt", file: Bool = true, cloud: Bool = true,
    download: CloudItemState.Download = .current, uploaded: Bool = true, uploading: Bool = false,
    failed: Bool = false, bytes: Int64 = 100
  ) -> CloudItemState {
    CloudItemState(
      url: URL(fileURLWithPath: "/tmp/\(name)"), isRegularFile: file, isUbiquitous: cloud,
      download: download, isUploaded: uploaded, isUploading: uploading, hasUploadError: failed,
      allocatedBytes: bytes)
  }

  func testOnlyFullyUploadedDownloadedFilesAreEvicted() {
    XCTAssertEqual(CloudEvictionPolicy.decide(Self.item()), .evict)
    XCTAssertEqual(CloudEvictionPolicy.decide(Self.item(download: .downloaded)), .evict)
    XCTAssertEqual(CloudEvictionPolicy.decide(Self.item(uploaded: false)), .skip(.notUploadedYet))
    XCTAssertEqual(CloudEvictionPolicy.decide(Self.item(uploading: true)), .skip(.uploadInProgress))
    XCTAssertEqual(CloudEvictionPolicy.decide(Self.item(failed: true)), .skip(.uploadFailed))
    XCTAssertEqual(CloudEvictionPolicy.decide(Self.item(download: .notDownloaded)), .skip(.alreadyOnlineOnly))
    XCTAssertEqual(CloudEvictionPolicy.decide(Self.item(download: .unknown)), .skip(.stateUnknown))
    XCTAssertEqual(CloudEvictionPolicy.decide(Self.item(cloud: false)), .skip(.notInICloud))
    XCTAssertEqual(CloudEvictionPolicy.decide(Self.item(file: false)), .skip(.notAFile))
  }

  func testEvictAllOnlyTouchesSafeFilesAndCountsBytes() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("icloud-\(UUID())")
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let folder = root.appendingPathComponent("Docs")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    for name in ["safe.txt", "pending.txt", "failed.txt"] {
      try Data("x".utf8).write(to: folder.appendingPathComponent(name))
    }
    let states: [String: CloudItemState] = [
      "safe.txt": Self.item("safe.txt", bytes: 500),
      "pending.txt": Self.item("pending.txt", uploaded: false),
      "failed.txt": Self.item("failed.txt", failed: true),
    ]
    let recorder = Recorder()
    let result = try CloudEvictor(iCloudRoot: root).evictAll(
      in: folder,
      stateOf: { states[$0.lastPathComponent] ?? Self.item("dir", file: false) },
      evict: { recorder.add($0.lastPathComponent) })
    XCTAssertEqual(recorder.names, ["safe.txt"])
    XCTAssertEqual(result.evicted, 1)
    XCTAssertEqual(result.freedBytes, 500)
    XCTAssertEqual(result.skippedNotUploaded, 2)
    // Nothing was deleted from disk by the evictor itself.
    XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: folder.path).count, 3)
  }

  func testFoldersOutsideICloudAreRefused() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("icloud-\(UUID())")
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let outside = FileManager.default.temporaryDirectory
    XCTAssertThrowsError(
      try CloudEvictor(iCloudRoot: root).evictAll(in: outside, evict: { _ in XCTFail("evicted") }))
  }

  func testEvictionErrorsAreReportedNotThrown() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("icloud-\(UUID())")
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    try Data("x".utf8).write(to: root.appendingPathComponent("a.txt"))
    let result = try CloudEvictor(iCloudRoot: root).evictAll(
      in: root, stateOf: { _ in Self.item("a.txt") },
      evict: { _ in throw CocoaError(.fileWriteUnknown) })
    XCTAssertEqual(result.evicted, 0)
    XCTAssertEqual(result.errors.count, 1)
  }
}

private final class Recorder: @unchecked Sendable {
  private let lock = NSLock()
  private var items: [String] = []
  func add(_ name: String) { lock.lock(); items.append(name); lock.unlock() }
  var names: [String] { lock.lock(); defer { lock.unlock() }; return items }
}

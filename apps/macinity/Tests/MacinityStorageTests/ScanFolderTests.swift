import Foundation
import XCTest

@testable import MacinityStorage

final class ScanFolderTests: XCTestCase {
  private let home = URL(fileURLWithPath: "/Users/someone")
  private func reject(_ path: String, sorting: Bool = false) -> ScanFolder.Rejection? {
    ScanFolder.rejection(for: URL(fileURLWithPath: path), sorting: sorting, home: home)
  }

  func testOrdinaryFoldersAndExternalDisksAreAccepted() {
    for path in [
      "/Users/someone/Photos 2019/Trip", "/Users/someone/Library Notes", "/Volumes/USB", "/Volumes/USB/DCIM",
      "/Users/someone/Library/CloudStorage/GoogleDrive-x/My Drive",
      "/Users/someone/Library/Mobile Documents/com~apple~CloudDocs",
    ] {
      XCTAssertNil(reject(path), path)
      XCTAssertNil(reject(path, sorting: true), path)
    }
  }

  func testSystemAppAndTrashFoldersAreRefused() {
    for path in [
      "/", "/Users", "/Volumes", "/System/Library", "/Library", "/Applications", "/usr/local", "/private/etc",
      "/Users/someone/Library", "/Users/someone/Library/Mail", "/Users/someone/Library/CloudStorage",
      "/Users/someone/.Trash/a",
    ] { XCTAssertEqual(reject(path), .system, path) }
  }

  func testPackagesAreRefusedIncludingTheirInsides() {
    XCTAssertEqual(reject("/Users/someone/Pictures/Photos Library.photoslibrary"), .package)
    XCTAssertEqual(reject("/Users/someone/Pictures/Photos Library.photoslibrary/originals/0"), .package)
  }

  func testHomeCanBeScannedButNotSorted() {
    XCTAssertNil(reject(home.path))
    XCTAssertEqual(reject(home.path, sorting: true), .home)
  }

  func testSymlinkToASystemFolderIsRefused() throws {
    let link = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createSymbolicLink(at: link, withDestinationURL: URL(fileURLWithPath: "/Library"))
    defer { try? FileManager.default.removeItem(at: link) }
    XCTAssertEqual(ScanFolder.rejection(for: link, sorting: false, home: home), .system)
  }

  func testPickedPresetMatchesThePresetEntry() {
    let picked = ScanFolder(URL(fileURLWithPath: ScanFolder.downloads.url.path, isDirectory: false))
    XCTAssertTrue(ScanFolder.filePresets.contains(picked))
  }

  func testOnlineOnlyFlag() {
    XCTAssertTrue(ScanFolder.isOnlineOnly(flags: 0x4000_0020))
    XCTAssertFalse(ScanFolder.isOnlineOnly(flags: 0x20))
  }
}

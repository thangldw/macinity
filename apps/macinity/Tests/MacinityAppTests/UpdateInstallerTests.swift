import CryptoKit
import Foundation
import XCTest

@testable import Macinity

final class UpdateInstallerTests: XCTestCase {
  func testChecksumHexMatchesCryptoKit() {
    let data = Data("macinity".utf8)
    let expected = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    XCTAssertEqual(UpdateChecksum.hex(of: data), expected)
  }

  func testExpectedHashReadsFirstTokenOnly() {
    let line = "4d7bca136fcc66a46c599318a8af7c572e9da1bbb77631c3920cd82c72304449  Macinity-3.6.2.dmg"
    XCTAssertEqual(
      UpdateChecksum.expectedHash(from: line),
      "4d7bca136fcc66a46c599318a8af7c572e9da1bbb77631c3920cd82c72304449")
  }

  func testExpectedHashRejectsMalformedFiles() {
    XCTAssertNil(UpdateChecksum.expectedHash(from: ""))
    XCTAssertNil(UpdateChecksum.expectedHash(from: "not-a-hash  file"))
    XCTAssertNil(UpdateChecksum.expectedHash(from: "abc123  file"))  // too short
  }

  func testMatchesAcceptsRightHashAndRejectsWrong() throws {
    let data = Data("payload".utf8)
    let good = UpdateChecksum.hex(of: data) + "  Macinity.dmg"
    XCTAssertNoThrow(try UpdateChecksum.matches(data: data, checksumFile: good))

    let wrong = String(repeating: "0", count: 64) + "  Macinity.dmg"
    XCTAssertThrowsError(try UpdateChecksum.matches(data: data, checksumFile: wrong)) {
      XCTAssertEqual($0 as? UpdateInstallError, .checksumMismatch)
    }
    XCTAssertThrowsError(try UpdateChecksum.matches(data: data, checksumFile: "junk")) {
      XCTAssertEqual($0 as? UpdateInstallError, .badChecksumFile)
    }
  }

  func testReleaseInfoSelectsDMGAndChecksum() {
    let version = SemanticVersion(major: 3, minor: 6, patch: 2)
    let info = ReleaseUpdateChecker.makeInfo(
      version: version,
      assets: [
        ("Macinity-3.6.2.dmg.sha256", URL(string: "https://x/Macinity-3.6.2.dmg.sha256")),
        ("Macinity-3.6.2.dmg", URL(string: "https://x/Macinity-3.6.2.dmg")),
        ("Source code (zip)", URL(string: "https://x/src.zip")),
      ])
    XCTAssertEqual(info.dmgName, "Macinity-3.6.2.dmg")
    XCTAssertEqual(info.dmgURL?.lastPathComponent, "Macinity-3.6.2.dmg")
    XCTAssertEqual(info.checksumURL?.lastPathComponent, "Macinity-3.6.2.dmg.sha256")
    XCTAssertTrue(info.isInstallable)
  }

  func testReleaseInfoWithoutDMGIsNotInstallable() {
    let info = ReleaseUpdateChecker.makeInfo(
      version: SemanticVersion(major: 1, minor: 0, patch: 0),
      assets: [("notes.txt", URL(string: "https://x/notes.txt"))])
    XCTAssertFalse(info.isInstallable)
  }

  func testLatestReleaseDecodesAssets() async throws {
    let json = """
      {"tag_name":"v3.6.2","assets":[
        {"name":"Macinity-3.6.2.dmg","browser_download_url":"https://x/a.dmg"},
        {"name":"Macinity-3.6.2.dmg.sha256","browser_download_url":"https://x/a.dmg.sha256"}]}
      """
    let checker = ReleaseUpdateChecker(session: StubSession(json: json))
    let info = try await checker.latestRelease()
    XCTAssertEqual(info?.version, SemanticVersion(major: 3, minor: 6, patch: 2))
    XCTAssertTrue(info?.isInstallable == true)
  }

  func testSwapperScriptUsesPositionalArgumentsAndNeverQuitsInline() {
    let script = UpdateInstaller.swapperScript()
    // Paths arrive as $1…$6, so nothing from a path is spliced into the script body.
    XCTAssertTrue(script.contains(#"kill -0 "$1""#))
    XCTAssertTrue(script.contains(#"/bin/mv "$3" "$4""#))  // old copy to the Trash first
    XCTAssertTrue(script.contains(#"/bin/mv "$2" "$3""#))  // staged copy into place
    XCTAssertTrue(script.contains(#"/usr/bin/open "$3""#))  // relaunch
    XCTAssertTrue(script.contains("xattr -dr com.apple.quarantine"))
  }

  func testSwapperReplacesTheAppOnlyAfterItQuit() throws {
    let result = try runSwapper(appStillRunning: false)
    XCTAssertEqual(result.status, 0)
    XCTAssertEqual(result.installed, "new")
    XCTAssertEqual(result.trashed, "old")
    XCTAssertFalse(result.stagedExists)
  }

  func testSwapperCancelsWhileTheAppIsStillRunning() throws {
    let result = try runSwapper(appStillRunning: true)
    XCTAssertEqual(result.status, 2)
    XCTAssertEqual(result.installed, "old")
    XCTAssertNil(result.trashed)
    XCTAssertFalse(result.stagedExists)
  }

  private func runSwapper(appStillRunning: Bool) throws -> (
    status: Int32, installed: String?, trashed: String?, stagedExists: Bool
  ) {
    let files = FileManager.default
    let root = files.temporaryDirectory.appendingPathComponent("swap test \(UUID().uuidString)")
    defer { try? files.removeItem(at: root) }
    let app = root.appendingPathComponent("Macinity.app")
    let staged = root.appendingPathComponent("staged.app")
    let trash = root.appendingPathComponent("trash.app")
    for (url, text) in [(app, "old"), (staged, "new")] {
      try files.createDirectory(at: url, withIntermediateDirectories: true)
      try text.write(to: url.appendingPathComponent("v"), atomically: true, encoding: .utf8)
    }
    let script = root.appendingPathComponent("swap.sh")
    try UpdateInstaller.swapperScript(waitSeconds: 1)
      .replacingOccurrences(of: "/usr/bin/open", with: "/usr/bin/true")
      .write(to: script, atomically: true, encoding: .utf8)

    let running = Process()
    running.executableURL = URL(fileURLWithPath: "/bin/sleep")
    running.arguments = [appStillRunning ? "30" : "0"]
    try running.run()
    if !appStillRunning { running.waitUntilExit() }
    defer { if running.isRunning { running.terminate() } }

    let status = try UpdateInstaller.defaultRunProcess(
      "/bin/sh",
      [
        script.path, String(running.processIdentifier), staged.path, app.path, trash.path, "",
        root.appendingPathComponent("log").path,
      ])
    func read(_ url: URL) -> String? {
      try? String(contentsOf: url.appendingPathComponent("v"), encoding: .utf8)
    }
    return (status, read(app), read(trash), files.fileExists(atPath: staged.path))
  }
}

private actor StubSession: URLSessionProtocol {
  let json: String
  init(json: String) { self.json = json }
  func data(for request: URLRequest) async throws -> (Data, URLResponse) {
    (
      Data(json.utf8),
      HTTPURLResponse(
        url: request.url!, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: nil)!
    )
  }
}

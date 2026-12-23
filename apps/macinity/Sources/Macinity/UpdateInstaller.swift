import AppKit
import CryptoKit
import Foundation
import MacinityCore

enum UpdateInstallError: LocalizedError, Equatable {
  case notInApplications
  case downloadFailed(Int)
  case badChecksumFile
  case checksumMismatch
  case mountFailed
  case appNotFoundInImage
  case signatureInvalid
  case installFailed(String)

  var errorDescription: String? {
    switch self {
    case .notInApplications:
      L10n.text(
        "Automatic update needs Macinity in the Applications folder. Download the DMG from GitHub and install it by hand.")
    case .downloadFailed(let status):
      String(format: L10n.text("The download failed (HTTP %d). Try again later."), status)
    case .badChecksumFile:
      L10n.text("The release checksum could not be read, so the download was not installed.")
    case .checksumMismatch:
      L10n.text("The download did not match its checksum and was discarded. Nothing was changed.")
    case .mountFailed:
      L10n.text("The downloaded disk image could not be opened.")
    case .appNotFoundInImage:
      L10n.text("The downloaded disk image did not contain Macinity.")
    case .signatureInvalid:
      L10n.text("The downloaded app failed its signature check and was discarded.")
    case .installFailed(let reason):
      String(format: L10n.text("The update could not be installed: %@"), reason)
    }
  }
}

/// Reads and verifies a release's checksum file, independent of any network or disk work so the
/// logic can be tested directly.
enum UpdateChecksum {
  static func hex(of data: Data) -> String {
    SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
  }

  /// A `.sha256` file is one line of `"<64 hex chars>  <file name>"`. Only the hash is used.
  static func expectedHash(from file: String) -> String? {
    guard let token = file.split(whereSeparator: \.isWhitespace).first.map(String.init),
      token.count == 64, token.allSatisfy(\.isHexDigit)
    else { return nil }
    return token.lowercased()
  }

  static func matches(data: Data, checksumFile: String) throws {
    guard let expected = expectedHash(from: checksumFile) else {
      throw UpdateInstallError.badChecksumFile
    }
    guard hex(of: data).lowercased() == expected else { throw UpdateInstallError.checksumMismatch }
  }
}

enum UpdateInstallStage: Equatable {
  case downloading
  case verifying
  case installing

  var message: String {
    switch self {
    case .downloading: L10n.text("Downloading the update…")
    case .verifying: L10n.text("Checking the download…")
    case .installing: L10n.text("Installing. Macinity will restart…")
    }
  }
}

/// Downloads a verified release and swaps it in for the running copy. The download, checksum check,
/// disk-image mount and signature check all happen while Macinity is still running; only the final
/// in-place swap and relaunch run from a short detached script, after the app quits.
struct UpdateInstaller {
  var session: any URLSessionProtocol = URLSession.shared
  var runProcess: @Sendable (_ launchPath: String, _ arguments: [String]) throws -> Int32 =
    UpdateInstaller.defaultRunProcess

  static let quitTimeoutSeconds = 30

  /// Builds the detached swapper. Paths arrive as separate arguments, never spliced into the
  /// script text, so a space or quote in a path cannot change what the script does.
  ///
  /// It never touches the installed app while that app is still running: if the quit does not
  /// happen within `waitSeconds`, the staged copy is removed and nothing else changes.
  static func swapperScript(waitSeconds: Int = quitTimeoutSeconds) -> String {
    """
    #!/bin/sh
    # $1 pid  $2 staged app  $3 destination  $4 trash target  $5 mount point  $6 log
    exec >>"$6" 2>&1
    i=0
    while kill -0 "$1" 2>/dev/null; do
      sleep 0.3
      i=$((i + 1))
      if [ "$i" -gt \(waitSeconds * 10 / 3) ]; then
        echo "Macinity did not quit; update cancelled"
        /bin/rm -rf "$2"
        exit 2
      fi
    done
    if ! /bin/mv "$3" "$4"; then
      /bin/rm -rf "$2"
      /usr/bin/open "$3"
      exit 1
    fi
    if ! /bin/mv "$2" "$3"; then
      /bin/mv "$4" "$3"
      /usr/bin/open "$3"
      exit 1
    fi
    /usr/bin/xattr -dr com.apple.quarantine "$3" 2>/dev/null
    [ -n "$5" ] && /usr/bin/hdiutil detach "$5" -quiet 2>/dev/null
    /usr/bin/open "$3"
    """
  }

  static func defaultRunProcess(_ launchPath: String, _ arguments: [String]) throws -> Int32 {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: launchPath)
    process.arguments = arguments
    process.standardOutput = FileHandle.nullDevice
    process.standardError = FileHandle.nullDevice
    try process.run()
    process.waitUntilExit()
    return process.terminationStatus
  }

  /// Runs a tool off the main thread so the window keeps drawing its progress text.
  private func run(_ launchPath: String, _ arguments: [String]) async -> Bool {
    let runProcess = runProcess
    return await Task.detached { (try? runProcess(launchPath, arguments)) == 0 }.value
  }

  /// Quits from the run loop, not from inside a main-actor task. `applicationShouldTerminate`
  /// answers later from its own main-actor task, and that task can never start while the task
  /// that called `terminate` is still on the main actor: the app would hang instead of quitting.
  @MainActor
  static func scheduleQuit() {
    RunLoop.main.perform(inModes: [.common]) {
      MainActor.assumeIsolated { NSApp.terminate(nil) }
    }
  }

  private func fetch(_ url: URL) async throws -> Data {
    var request = URLRequest(url: url)
    request.httpMethod = "GET"
    request.setValue("Macinity/\(AppMetadata.version)", forHTTPHeaderField: "User-Agent")
    let (data, response) = try await session.data(for: request)
    let status = (response as? HTTPURLResponse)?.statusCode ?? 0
    guard (200..<300).contains(status) else { throw UpdateInstallError.downloadFailed(status) }
    return data
  }

  /// Downloads and verifies the release, stages the new bundle next to the installed one, then
  /// hands off to the detached swapper and quits. It only ever returns by throwing.
  @MainActor
  func installAndRelaunch(
    _ info: ReleaseInfo,
    bundleURL: URL = Bundle.main.bundleURL,
    progress: @MainActor (UpdateInstallStage) -> Void
  ) async throws {
    guard let dmgURL = info.dmgURL, let checksumURL = info.checksumURL else {
      throw UpdateInstallError.badChecksumFile
    }
    // Only ever replace an app that lives in a top-level Applications folder.
    let destination = bundleURL.resolvingSymlinksInPath()
    guard destination.deletingLastPathComponent().lastPathComponent == "Applications" else {
      throw UpdateInstallError.notInApplications
    }

    progress(.downloading)
    async let dmgBytes = fetch(dmgURL)
    async let checksumBytes = fetch(checksumURL)
    let (data, checksumData) = try await (dmgBytes, checksumBytes)

    progress(.verifying)
    let checksumFile = String(decoding: checksumData, as: UTF8.self)
    try UpdateChecksum.matches(data: data, checksumFile: checksumFile)

    let work = try FileManager.default.url(
      for: .itemReplacementDirectory, in: .userDomainMask,
      appropriateFor: destination, create: true)
    defer { try? FileManager.default.removeItem(at: work) }
    let dmgPath = work.appendingPathComponent(info.dmgName ?? "Macinity.dmg")
    try data.write(to: dmgPath)

    let mountPoint = work.appendingPathComponent("mnt")
    guard
      await run(
        "/usr/bin/hdiutil",
        [
          "attach", dmgPath.path, "-nobrowse", "-readonly", "-mountpoint", mountPoint.path,
          "-quiet",
        ])
    else { throw UpdateInstallError.mountFailed }
    var detached = false
    defer {
      if !detached { _ = try? runProcess("/usr/bin/hdiutil", ["detach", mountPoint.path, "-quiet"]) }
    }

    let mountedApp = mountPoint.appendingPathComponent("Macinity.app")
    guard let bundle = Bundle(url: mountedApp), bundle.bundleIdentifier == "com.thang.toolbox",
      let version = bundle.infoDictionary?["CFBundleShortVersionString"] as? String,
      SemanticVersion(version) == info.version
    else {
      throw UpdateInstallError.appNotFoundInImage
    }
    guard await run("/usr/bin/codesign", ["--verify", "--deep", "--strict", mountedApp.path])
    else { throw UpdateInstallError.signatureInvalid }

    progress(.installing)
    // Stage inside Applications so the final swap is a same-volume rename. Copying here also
    // proves the folder is writable before we quit, so the detached rename cannot be denied.
    let staged = destination.deletingLastPathComponent()
      .appendingPathComponent(".Macinity-update.app")
    try? FileManager.default.removeItem(at: staged)
    guard await run("/usr/bin/ditto", [mountedApp.path, staged.path]) else {
      try? FileManager.default.removeItem(at: staged)
      throw UpdateInstallError.installFailed(L10n.text("could not write to the Applications folder"))
    }
    _ = await run("/usr/bin/xattr", ["-dr", "com.apple.quarantine", staged.path])
    detached = await run("/usr/bin/hdiutil", ["detach", mountPoint.path, "-quiet"])

    // The staged app stays in Applications for a same-volume rename. Only the script and its log
    // must outlive this function's work directory, so they go in their own temp folder.
    let keep = FileManager.default.temporaryDirectory
      .appendingPathComponent("macinity-update-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: keep, withIntermediateDirectories: true)
    let liveScript = keep.appendingPathComponent("swap.sh")
    try Self.swapperScript().write(to: liveScript, atomically: true, encoding: .utf8)
    let log = keep.appendingPathComponent("swap.log")

    let trash = FileManager.default.homeDirectoryForCurrentUser
      .appendingPathComponent(".Trash")
      .appendingPathComponent(
        "Macinity \(AppMetadata.version) \(Self.timestamp()).app")

    let launcher = Process()
    launcher.executableURL = URL(fileURLWithPath: "/bin/sh")
    launcher.arguments = [
      liveScript.path, String(ProcessInfo.processInfo.processIdentifier),
      staged.path, destination.path, trash.path, "", log.path,
    ]
    try launcher.run()
    Self.scheduleQuit()
    // Normally the app is gone within a second. Still being here means the quit was refused, and
    // the script has cancelled the update by now.
    try? await Task.sleep(nanoseconds: UInt64(Self.quitTimeoutSeconds + 5) * 1_000_000_000)
    throw UpdateInstallError.installFailed(
      L10n.text("Macinity could not quit. Nothing was changed."))
  }

  private static func timestamp() -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyyMMdd-HHmmss"
    return formatter.string(from: Date())
  }
}

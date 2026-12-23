import Foundation
import MacinityCore

/// A large and/or long-unused file found by `LargeFileFinder`.
struct LargeFile: Identifiable, Sendable, Equatable {
  let url: URL
  let bytes: Int64
  let modifiedAt: Date?
  let lastOpenedAt: Date?
  var id: String { url.path }

  /// The most recent sign the file was used. Last-open time is not always recorded, so the
  /// modification time is the fallback rather than treating the file as never used.
  var lastUsedAt: Date? {
    [lastOpenedAt, modifiedAt].compactMap { $0 }.max()
  }

  func daysUnused(now: Date) -> Int? {
    lastUsedAt.map { max(0, Int(now.timeIntervalSince($0) / 86_400)) }
  }
}

struct LargeFileCriteria: Sendable, Equatable {
  var minimumBytes: Int64 = 100 * 1_048_576
  /// 0 means "any age".
  var unusedForDays = 0
}

struct LargeFileScanResult: Sendable {
  let files: [LargeFile]
  let visited: Int
  /// True when the scan stopped at a limit, so the list may be incomplete.
  let truncated: Bool
  let unreadable: Int
  var totalBytes: Int64 { files.reduce(0) { $0 + $1.bytes } }
}

struct LargeFileFinder: Sendable {
  static let maximumResults = 1_000
  static let maximumVisited = 1_000_000

  /// Pure decision used by the scan and by tests.
  static func matches(_ file: LargeFile, _ criteria: LargeFileCriteria, now: Date) -> Bool {
    guard file.bytes >= criteria.minimumBytes else { return false }
    guard criteria.unusedForDays > 0 else { return true }
    // A file with no usable date is not reported as "old": removing it would be a guess.
    guard let days = file.daysUnused(now: now) else { return false }
    return days >= criteria.unusedForDays
  }

  func scan(
    root: URL, criteria: LargeFileCriteria, now: Date = Date(),
    isCancelled: @Sendable () -> Bool = { false }
  ) -> LargeFileScanResult {
    let keys: [URLResourceKey] = [
      .isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey, .totalFileAllocatedSizeKey,
      .contentModificationDateKey, .contentAccessDateKey,
    ]
    var found: [LargeFile] = []
    var visited = 0
    var unreadable = 0
    var truncated = false
    let manager = FileManager()
    guard
      let enumerator = manager.enumerator(
        at: root, includingPropertiesForKeys: keys,
        options: [.skipsHiddenFiles, .skipsPackageDescendants],
        errorHandler: { _, _ in true })
    else { return LargeFileScanResult(files: [], visited: 0, truncated: false, unreadable: 1) }
    for case let url as URL in enumerator {
      if isCancelled() { truncated = true; break }
      visited += 1
      if visited > Self.maximumVisited { truncated = true; break }
      guard let values = try? url.resourceValues(forKeys: Set(keys)) else {
        unreadable += 1
        continue
      }
      // Symlinks and non-regular files are never candidates.
      guard values.isSymbolicLink != true, values.isRegularFile == true else { continue }
      let bytes = Int64(values.totalFileAllocatedSize ?? values.fileSize ?? 0)
      guard bytes >= criteria.minimumBytes else { continue }
      let file = LargeFile(
        url: url, bytes: bytes, modifiedAt: values.contentModificationDate,
        lastOpenedAt: values.contentAccessDate)
      if Self.matches(file, criteria, now: now) { found.append(file) }
    }
    found.sort { $0.bytes > $1.bytes }
    if found.count > Self.maximumResults { found = Array(found.prefix(Self.maximumResults)); truncated = true }
    return LargeFileScanResult(files: found, visited: visited, truncated: truncated, unreadable: unreadable)
  }

  /// Moves the chosen files to the Trash (restorable). Every path must sit inside `root`.
  func moveToTrash(files: [LargeFile], within root: URL) -> TrashResult {
    let manager = FileManager()
    let resolvedRoot = root.resolvingSymlinksInPath().standardizedFileURL
    var moved = 0
    var bytes: Int64 = 0
    var errors: [String] = []
    var moves: [TrashMoveRecord] = []
    for file in files {
      do {
        let validated = try PathSafetyPolicy.validate(
          candidate: file.url, allowedRoots: [resolvedRoot])
        var trashedURL: NSURL?
        try manager.trashItem(at: validated, resultingItemURL: &trashedURL)
        moved += 1
        bytes += file.bytes
        if let trashedURL {
          moves.append(
            TrashMoveRecord(
              originalPath: validated.path, trashPath: (trashedURL as URL).path, bytes: file.bytes))
        }
      } catch { errors.append("\(file.url.lastPathComponent): \(error.localizedDescription)") }
    }
    return TrashResult(
      movedCount: moved, movedBytes: bytes, errors: errors, reportURL: nil, moves: moves)
  }
}

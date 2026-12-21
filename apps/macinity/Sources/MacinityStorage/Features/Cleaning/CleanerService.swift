import Foundation
import MacinityCore

enum CleanerError: LocalizedError {
  case unsafePath(String)

  var errorDescription: String? {
    switch self {
    case .unsafePath(let path):
      return "Đường dẫn không an toàn đã bị chặn: \(path)"
    }
  }
}

enum CleanupRemovalMethod: Equatable, Sendable {
  case trash
  case permanentForTesting
}

struct CleanerService: Sendable {
  let homeURL: URL
  let removalMethod: CleanupRemovalMethod

  init(
    homeURL: URL = FileManager.default.homeDirectoryForCurrentUser,
    removalMethod: CleanupRemovalMethod = .trash
  ) {
    self.homeURL = homeURL.standardizedFileURL
    self.removalMethod = removalMethod
  }

  func url(for target: CleaningTarget) throws -> URL {
    try validatedURL(for: target)
  }

  func validatedURL(for target: CleaningTarget) throws -> URL {
    let candidate = homeURL.appendingPathComponent(target.relativePath, isDirectory: true)
    do {
      return try PathSafetyPolicy.validate(candidate: candidate, allowedRoots: [homeURL])
    } catch {
      throw CleanerError.unsafePath(candidate.standardizedFileURL.path)
    }
  }

  func scan(targets: [CleaningTarget]) async -> [ScanResult] {
    await withTaskGroup(of: ScanResult.self) { group in
      for target in targets {
        group.addTask {
          do {
            return ScanResult(target: target, bytes: try size(of: try url(for: target)), issue: nil)
          } catch {
            return ScanResult(target: target, bytes: 0, issue: error.localizedDescription)
          }
        }
      }

      var results: [ScanResult] = []
      for await result in group { results.append(result) }
      let order = Dictionary(uniqueKeysWithValues: targets.enumerated().map { ($1.id, $0) })
      return results.sorted { order[$0.id, default: 0] < order[$1.id, default: 0] }
    }
  }

  func size(of root: URL) throws -> Int64 {
    let manager = FileManager()
    var isDirectory: ObjCBool = false
    guard manager.fileExists(atPath: root.path, isDirectory: &isDirectory) else { return 0 }
    guard isDirectory.boolValue else {
      let values = try root.resourceValues(forKeys: [.fileSizeKey])
      return Int64(values.fileSize ?? 0)
    }

    let keys: Set<URLResourceKey> = [
      .isRegularFileKey, .isSymbolicLinkKey, .fileAllocatedSizeKey, .totalFileAllocatedSizeKey,
      .fileSizeKey,
    ]
    guard
      let enumerator = manager.enumerator(
        at: root,
        includingPropertiesForKeys: Array(keys),
        options: [],
        errorHandler: { _, _ in true }
      )
    else { return 0 }

    var total: Int64 = 0
    for case let fileURL as URL in enumerator {
      let values = try? fileURL.resourceValues(forKeys: keys)
      guard values?.isRegularFile == true, values?.isSymbolicLink != true else { continue }
      total += Int64(
        max(
          values?.totalFileAllocatedSize ?? 0, values?.fileAllocatedSize ?? 0, values?.fileSize ?? 0
        ))
    }
    return total
  }

  /// Permanently deletes items that a previous cleanup moved to the Trash.
  ///
  /// Moving to the Trash does not free disk space, so this lets the user finish the job for
  /// exactly the items Macinity just moved, without touching anything else already in the Trash.
  /// Every path is validated to be inside `~/.Trash` before it is removed.
  func purge(moves: [TrashMoveRecord]) -> (freedBytes: Int64, purged: [TrashMoveRecord], errors: [String]) {
    let manager = FileManager()
    let trashRoot = homeURL.appendingPathComponent(".Trash", isDirectory: true)
    var freed: Int64 = 0
    var purged: [TrashMoveRecord] = []
    var errors: [String] = []
    for move in moves {
      let url = URL(fileURLWithPath: move.trashPath)
      do {
        let validated = try PathSafetyPolicy.validate(candidate: url, allowedRoots: [trashRoot])
        guard manager.fileExists(atPath: validated.path) else {
          purged.append(move)  // Already gone (e.g. the user emptied the Trash).
          continue
        }
        let bytes = (try? size(of: validated)) ?? move.bytes
        try manager.removeItem(at: validated)
        freed += bytes
        purged.append(move)
      } catch {
        errors.append("\(url.lastPathComponent): \(error.localizedDescription)")
      }
    }
    return (freed, purged, errors)
  }

  func clean(target: CleaningTarget) -> CleanupResult {
    do {
      let root = try url(for: target)
      let before = (try? size(of: root)) ?? 0
      let manager = FileManager()
      let effectiveRemovalMethod: CleanupRemovalMethod =
        target.relativePath == ".Trash" ? .permanentForTesting : removalMethod
      let recoverable = effectiveRemovalMethod == .trash
      guard manager.fileExists(atPath: root.path) else {
        return CleanupResult(
          target: target, affectedBytes: 0, removedItems: 0, errors: [],
          recoverable: recoverable, moves: [])
      }

      let children = try manager.contentsOfDirectory(
        at: root,
        includingPropertiesForKeys: nil,
        options: []
      )
      var removed = 0
      var errors: [String] = []
      var moves: [TrashMoveRecord] = []
      for child in children {
        do {
          let validatedChild = try PathSafetyPolicy.validate(
            candidate: child, allowedRoots: [root])
          let childBytes = (try? size(of: validatedChild)) ?? 0
          switch effectiveRemovalMethod {
          case .trash:
            var trashedURL: NSURL?
            try manager.trashItem(at: validatedChild, resultingItemURL: &trashedURL)
            if let trashedURL {
              moves.append(
                TrashMoveRecord(
                  originalPath: validatedChild.path, trashPath: (trashedURL as URL).path,
                  bytes: childBytes))
            }
          case .permanentForTesting:
            try manager.removeItem(at: validatedChild)
          }
          removed += 1
        } catch {
          errors.append("\(child.lastPathComponent): \(error.localizedDescription)")
        }
      }
      let after = (try? size(of: root)) ?? 0
      return CleanupResult(
        target: target,
        affectedBytes: max(0, before - after),
        removedItems: removed,
        errors: errors,
        recoverable: recoverable,
        moves: moves
      )
    } catch {
      return CleanupResult(
        target: target, affectedBytes: 0, removedItems: 0, errors: [error.localizedDescription],
        recoverable: removalMethod == .trash && target.relativePath != ".Trash", moves: [])
    }
  }
}

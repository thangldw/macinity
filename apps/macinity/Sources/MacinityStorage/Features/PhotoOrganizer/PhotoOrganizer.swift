import AVFoundation
import Foundation
import ImageIO
import MacinityCore

enum OrganizeDateMode: String, CaseIterable, Identifiable, Sendable {
  /// Capture date from the photo's metadata, falling back to the file's creation date.
  case taken
  /// The file's creation date only.
  case created
  var id: String { rawValue }
}

enum OrganizeDateSource: String, Sendable {
  case metadata, created, modified
}

struct OrganizeCandidate: Sendable, Equatable {
  let url: URL
  /// Raw EXIF-style date text such as `2024:05:17 10:22:31`; has no time zone.
  let metadataDate: String?
  let created: Date?
  let modified: Date?
}

struct PlannedMove: Identifiable, Sendable, Equatable {
  let source: URL
  let destination: URL
  let month: String
  let dateSource: OrganizeDateSource
  var id: String { source.path }
}

struct OrganizePlan: Sendable {
  let moves: [PlannedMove]
  let alreadyOrganized: Int
  let undated: Int
  var months: [String: Int] {
    Dictionary(moves.map { ($0.month, 1) }, uniquingKeysWith: +)
  }
}

struct OrganizeJournal: Codable, Sendable {
  struct Entry: Codable, Sendable { let from: String; let to: String }
  let id: UUID
  let root: String
  let createdAt: Date
  var entries: [Entry]
  var createdDirectories: [String]
}

struct OrganizeResult: Sendable {
  let moved: Int
  let errors: [String]
  let journalID: UUID?
}

enum PhotoOrganizer {
  static let videoExtensions: Set<String> = ["mov", "mp4", "m4v"]
  static let extensions: Set<String> = videoExtensions.union(NoteImageRules.imageExtensions.union([
    "dng", "cr2", "cr3", "nef", "arw", "raf", "orf", "rw2",
  ]))

  // MARK: Pure planning

  /// `YYYYMM` from EXIF text. Rejects impossible values (e.g. `0000:00:00`) instead of
  /// producing a nonsense folder; no time-zone conversion, so the date matches what the camera showed.
  static func month(fromMetadata text: String?, currentYear: Int) -> String? {
    guard let text, text.count >= 7 else { return nil }
    let chars = Array(text.prefix(7))
    guard chars[4] == ":" || chars[4] == "-",
      let year = Int(String(chars[0..<4])), let month = Int(String(chars[5..<7])),
      (1970...(currentYear + 1)).contains(year), (1...12).contains(month)
    else { return nil }
    return String(format: "%04d%02d", year, month)
  }

  static func month(from date: Date, calendar: Calendar = .current) -> String {
    let parts = calendar.dateComponents([.year, .month], from: date)
    return String(format: "%04d%02d", parts.year ?? 0, parts.month ?? 0)
  }

  static func isMonthFolderName(_ name: String) -> Bool {
    name.count == 6 && name.allSatisfy(\.isNumber) && (1...12).contains(Int(name.suffix(2)) ?? 0)
  }

  static func plan(
    candidates: [OrganizeCandidate], root: URL, mode: OrganizeDateMode,
    fileExists: (URL) -> Bool, calendar: Calendar = .current, now: Date = Date()
  ) -> OrganizePlan {
    let currentYear = calendar.component(.year, from: now)
    var moves: [PlannedMove] = []
    var taken = Set<String>()
    var alreadyOrganized = 0
    var undated = 0
    for candidate in candidates.sorted(by: { $0.url.path < $1.url.path }) {
      var month: String?
      var source = OrganizeDateSource.created
      if mode == .taken, let value = Self.month(fromMetadata: candidate.metadataDate, currentYear: currentYear) {
        month = value
        source = .metadata
      } else if let created = candidate.created {
        month = Self.month(from: created, calendar: calendar)
        source = .created
      } else if let modified = candidate.modified {
        month = Self.month(from: modified, calendar: calendar)
        source = .modified
      }
      guard let month else { undated += 1; continue }
      let folder = root.appendingPathComponent(month, isDirectory: true)
      if candidate.url.deletingLastPathComponent().standardizedFileURL.path == folder.standardizedFileURL.path {
        alreadyOrganized += 1
        continue
      }
      var destination = folder.appendingPathComponent(candidate.url.lastPathComponent)
      var counter = 2
      let stem = (candidate.url.lastPathComponent as NSString).deletingPathExtension
      let ext = candidate.url.pathExtension
      while fileExists(destination) || taken.contains(destination.path.lowercased()) {
        destination = folder.appendingPathComponent(ext.isEmpty ? "\(stem) (\(counter))" : "\(stem) (\(counter)).\(ext)")
        counter += 1
      }
      taken.insert(destination.path.lowercased())
      moves.append(PlannedMove(source: candidate.url, destination: destination, month: month, dateSource: source))
    }
    return OrganizePlan(moves: moves, alreadyOrganized: alreadyOrganized, undated: undated)
  }

  // MARK: File access

  static func candidates(in root: URL, includeSubfolders: Bool, isCancelled: @Sendable () -> Bool = { false }) -> [OrganizeCandidate] {
    let keys: [URLResourceKey] = [.isRegularFileKey, .isSymbolicLinkKey, .creationDateKey, .contentModificationDateKey]
    var options: FileManager.DirectoryEnumerationOptions = [.skipsHiddenFiles, .skipsPackageDescendants]
    if !includeSubfolders { options.insert(.skipsSubdirectoryDescendants) }
    guard let enumerator = FileManager().enumerator(
      at: root, includingPropertiesForKeys: keys, options: options, errorHandler: { _, _ in true })
    else { return [] }
    var result: [OrganizeCandidate] = []
    for case let url as URL in enumerator {
      if isCancelled() { break }
      guard extensions.contains(url.pathExtension.lowercased()),
        !PhotoTrashService.isInsideTrash(url),
        let values = try? url.resourceValues(forKeys: Set(keys)),
        values.isRegularFile == true, values.isSymbolicLink != true,
        !ScanFolder.isOnlineOnly(url)
      else { continue }
      result.append(
        OrganizeCandidate(
          url: url,
          metadataDate: videoExtensions.contains(url.pathExtension.lowercased())
            ? nil : captureDate(of: url), created: values.creationDate,
          modified: values.contentModificationDate))
    }
    return result
  }

  /// Fills in recording dates for videos, which AVFoundation only reads asynchronously.
  static func addingVideoDates(_ candidates: [OrganizeCandidate]) async -> [OrganizeCandidate] {
    var result: [OrganizeCandidate] = []
    result.reserveCapacity(candidates.count)
    for candidate in candidates {
      guard !Task.isCancelled, candidate.metadataDate == nil,
        videoExtensions.contains(candidate.url.pathExtension.lowercased())
      else { result.append(candidate); continue }
      result.append(
        OrganizeCandidate(
          url: candidate.url, metadataDate: await videoCaptureDate(of: candidate.url),
          created: candidate.created, modified: candidate.modified))
    }
    return result
  }

  static func videoCaptureDate(of url: URL) async -> String? {
    guard let item = try? await AVURLAsset(url: url).load(.creationDate) else { return nil }
    let text = try? await item.load(.stringValue)
    let date = try? await item.load(.dateValue)
    return videoDateText(string: text, date: date)
  }

  /// Text with its own offset is the camera's local time and is used as written. UTC text (`Z`)
  /// or a bare date is converted to this Mac's time zone first.
  static func videoDateText(string: String?, date: Date?, calendar: Calendar = .current) -> String? {
    if let string, !string.hasSuffix("Z"), string.contains("T") { return string }
    guard let date = date ?? string.flatMap({ ISO8601DateFormatter().date(from: $0) }) else { return string }
    let parts = calendar.dateComponents([.year, .month, .day], from: date)
    return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
  }

  static func captureDate(of url: URL) -> String? {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
      let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
    else { return nil }
    let exif = properties[kCGImagePropertyExifDictionary] as? [CFString: Any]
    let tiff = properties[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
    return (exif?[kCGImagePropertyExifDateTimeOriginal] as? String)
      ?? (exif?[kCGImagePropertyExifDateTimeDigitized] as? String)
      ?? (tiff?[kCGImagePropertyTIFFDateTime] as? String)
  }

  // MARK: Apply and undo

  static func journalDirectory() -> URL {
    AppMetadata.applicationSupportDirectory().appendingPathComponent("organize-journals")
  }

  /// Renames within the same folder tree; never overwrites. Progress is journalled so the whole
  /// batch can be undone.
  static func apply(plan: OrganizePlan, root: URL, journalDirectory: URL = journalDirectory(), isCancelled: @Sendable () -> Bool = { false }) -> OrganizeResult {
    let manager = FileManager()
    let resolvedRoot = root.resolvingSymlinksInPath().standardizedFileURL
    var journal = OrganizeJournal(id: UUID(), root: resolvedRoot.path, createdAt: Date(), entries: [], createdDirectories: [])
    var errors: [String] = []
    guard !plan.moves.isEmpty else { return OrganizeResult(moved: 0, errors: [], journalID: nil) }
    // The full intent is on disk before the first move, so a crash or quit part-way can still be
    // undone (undo skips files that never moved). Without an undo record, nothing is moved.
    var intent = journal
    intent.entries = plan.moves.map {
      .init(
        from: resolvedPath($0.source, from: root, to: resolvedRoot),
        to: resolvedPath($0.destination, from: root, to: resolvedRoot))
    }
    intent.createdDirectories = Set(plan.moves.map { $0.destination.deletingLastPathComponent() })
      .map { resolvedPath($0, from: root, to: resolvedRoot) }
      .filter { !manager.fileExists(atPath: $0) }
    do { try save(intent, in: journalDirectory) } catch {
      return OrganizeResult(
        moved: 0, errors: ["Undo record could not be saved: \(error.localizedDescription)"], journalID: nil)
    }
    for move in plan.moves {
      if isCancelled() { break }
      do {
        let source = try PathSafetyPolicy.validate(candidate: move.source, allowedRoots: [resolvedRoot])
        let destination = try PathSafetyPolicy.validate(candidate: move.destination, allowedRoots: [resolvedRoot])
        guard !manager.fileExists(atPath: destination.path) else {
          errors.append("\(source.lastPathComponent): destination exists")
          continue
        }
        let folder = destination.deletingLastPathComponent()
        if !manager.fileExists(atPath: folder.path) {
          try manager.createDirectory(at: folder, withIntermediateDirectories: false)
          journal.createdDirectories.append(folder.path)
        }
        try manager.moveItem(at: source, to: destination)
        journal.entries.append(.init(from: source.path, to: destination.path))
      } catch { errors.append("\(move.source.lastPathComponent): \(error.localizedDescription)") }
    }
    let file = journalDirectory.appendingPathComponent("\(journal.id.uuidString).json")
    guard !journal.entries.isEmpty else {
      try? manager.removeItem(at: file)
      return OrganizeResult(moved: 0, errors: errors, journalID: nil)
    }
    do { try save(journal, in: journalDirectory) } catch {
      errors.append("Undo record could not be updated: \(error.localizedDescription)")
    }
    return OrganizeResult(moved: journal.entries.count, errors: errors, journalID: journal.id)
  }

  private static func resolvedPath(_ url: URL, from root: URL, to resolvedRoot: URL) -> String {
    let path = url.standardizedFileURL.path, prefix = root.standardizedFileURL.path
    return path.hasPrefix(prefix + "/") ? resolvedRoot.path + path.dropFirst(prefix.count) : path
  }

  private static func save(_ journal: OrganizeJournal, in directory: URL) throws {
    try FileManager().createDirectory(at: directory, withIntermediateDirectories: true)
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    try encoder.encode(journal).write(
      to: directory.appendingPathComponent("\(journal.id.uuidString).json"), options: .atomic)
  }

  static func latestJournal(in directory: URL = journalDirectory()) -> OrganizeJournal? {
    let files = (try? FileManager().contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    return files.filter { $0.pathExtension == "json" }
      .compactMap { try? decoder.decode(OrganizeJournal.self, from: Data(contentsOf: $0)) }
      .max { $0.createdAt < $1.createdAt }
  }

  /// Moves files back to where they were. Skips any file that has since moved or whose old spot
  /// is taken, and removes only month folders this batch created and that are now empty.
  static func undo(_ journal: OrganizeJournal, journalDirectory: URL = journalDirectory()) -> (restored: Int, errors: [String]) {
    let manager = FileManager()
    var restored = 0
    var errors: [String] = []
    for entry in journal.entries.reversed() {
      guard manager.fileExists(atPath: entry.to) else {
        errors.append("\((entry.to as NSString).lastPathComponent): no longer there")
        continue
      }
      guard !manager.fileExists(atPath: entry.from) else {
        errors.append("\((entry.from as NSString).lastPathComponent): original spot is taken")
        continue
      }
      do {
        try manager.moveItem(atPath: entry.to, toPath: entry.from)
        restored += 1
      } catch { errors.append("\((entry.to as NSString).lastPathComponent): \(error.localizedDescription)") }
    }
    for path in journal.createdDirectories {
      if (try? manager.contentsOfDirectory(atPath: path))?.isEmpty == true { try? manager.removeItem(atPath: path) }
    }
    if errors.isEmpty { try? manager.removeItem(at: journalDirectory.appendingPathComponent("\(journal.id.uuidString).json")) }
    return (restored, errors)
  }
}

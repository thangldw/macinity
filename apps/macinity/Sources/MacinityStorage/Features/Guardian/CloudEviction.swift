import Foundation
import MacinityCore

/// What macOS reports about one iCloud Drive file. Kept as plain values so the safety rule
/// can be tested without touching iCloud.
struct CloudItemState: Sendable, Equatable {
  enum Download: Sendable, Equatable {
    case current
    case downloaded
    case notDownloaded
    case unknown
  }

  let url: URL
  let isRegularFile: Bool
  let isUbiquitous: Bool
  let download: Download
  let isUploaded: Bool
  let isUploading: Bool
  let hasUploadError: Bool
  let allocatedBytes: Int64
}

enum CloudEvictionDecision: Sendable, Equatable {
  case evict
  case skip(Reason)

  enum Reason: Sendable, Equatable {
    case notAFile
    case notInICloud
    case alreadyOnlineOnly
    case notUploadedYet
    case uploadInProgress
    case uploadFailed
    case stateUnknown
  }
}

/// Removing the local copy is only acceptable when iCloud demonstrably holds the file.
enum CloudEvictionPolicy {
  static func decide(_ state: CloudItemState) -> CloudEvictionDecision {
    guard state.isRegularFile else { return .skip(.notAFile) }
    guard state.isUbiquitous else { return .skip(.notInICloud) }
    switch state.download {
    case .notDownloaded: return .skip(.alreadyOnlineOnly)
    case .unknown: return .skip(.stateUnknown)
    case .current, .downloaded: break
    }
    if state.hasUploadError { return .skip(.uploadFailed) }
    if state.isUploading { return .skip(.uploadInProgress) }
    guard state.isUploaded else { return .skip(.notUploadedYet) }
    return .evict
  }
}

struct CloudEvictionResult: Sendable, Equatable {
  var evicted = 0
  var freedBytes: Int64 = 0
  var skippedNotUploaded = 0
  var skippedOther = 0
  var errors: [String] = []
}

/// Frees disk space held by iCloud Drive files by asking macOS to drop the local copy
/// (`evictUbiquitousItem`). The file stays in iCloud and downloads again when opened.
/// This never calls `removeItem`, so a bug here cannot delete cloud data.
struct CloudEvictor: Sendable {
  let iCloudRoot: URL

  init(
    iCloudRoot: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
      "Library/Mobile Documents/com~apple~CloudDocs", isDirectory: true)
  ) {
    self.iCloudRoot = iCloudRoot
  }

  /// Only the iCloud Drive folder (or something inside it) may be evicted.
  func validate(_ folder: URL) throws -> URL {
    let resolvedRoot = iCloudRoot.resolvingSymlinksInPath().standardizedFileURL
    if folder.resolvingSymlinksInPath().standardizedFileURL.path == resolvedRoot.path {
      return resolvedRoot
    }
    return try PathSafetyPolicy.validate(candidate: folder, allowedRoots: [iCloudRoot])
  }

  func state(of url: URL) -> CloudItemState {
    let keys: Set<URLResourceKey> = [
      .isRegularFileKey, .isUbiquitousItemKey, .ubiquitousItemDownloadingStatusKey,
      .ubiquitousItemIsUploadedKey, .ubiquitousItemIsUploadingKey, .ubiquitousItemUploadingErrorKey,
      .fileAllocatedSizeKey,
    ]
    guard let values = try? url.resourceValues(forKeys: keys) else {
      return CloudItemState(
        url: url, isRegularFile: true, isUbiquitous: true, download: .unknown, isUploaded: false,
        isUploading: false, hasUploadError: false, allocatedBytes: 0)
    }
    let download: CloudItemState.Download
    switch values.ubiquitousItemDownloadingStatus {
    case .current?: download = .current
    case .downloaded?: download = .downloaded
    case .notDownloaded?: download = .notDownloaded
    default: download = .unknown
    }
    return CloudItemState(
      url: url, isRegularFile: values.isRegularFile ?? false,
      isUbiquitous: values.isUbiquitousItem ?? false, download: download,
      isUploaded: values.ubiquitousItemIsUploaded ?? false,
      isUploading: values.ubiquitousItemIsUploading ?? false,
      hasUploadError: values.ubiquitousItemUploadingError != nil,
      allocatedBytes: Int64(values.fileAllocatedSize ?? 0))
  }

  /// Walks `folder` and evicts every file the policy allows. `evict` is injectable for tests.
  func evictAll(
    in folder: URL,
    stateOf: (@Sendable (URL) -> CloudItemState)? = nil,
    evict: @Sendable (URL) throws -> Void = { try FileManager.default.evictUbiquitousItem(at: $0) }
  ) throws -> CloudEvictionResult {
    let root = try validate(folder)
    var result = CloudEvictionResult()
    guard
      let walker = FileManager.default.enumerator(
        at: root, includingPropertiesForKeys: [.isRegularFileKey],
        options: [.skipsPackageDescendants, .skipsHiddenFiles])
    else { return result }
    let read = stateOf ?? { self.state(of: $0) }
    var visited = 0
    for case let url as URL in walker {
      visited += 1
      if visited % 256 == 0, Task.isCancelled { break }
      let item = read(url)
      switch CloudEvictionPolicy.decide(item) {
      case .evict:
        do {
          try evict(url)
          result.evicted += 1
          result.freedBytes += item.allocatedBytes
        } catch {
          result.errors.append(url.lastPathComponent + ": " + error.localizedDescription)
        }
      case .skip(.notUploadedYet), .skip(.uploadInProgress), .skip(.uploadFailed):
        result.skippedNotUploaded += 1
      case .skip(.notAFile), .skip(.alreadyOnlineOnly):
        break
      case .skip:
        result.skippedOther += 1
      }
    }
    return result
  }
}

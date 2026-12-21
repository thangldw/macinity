import Foundation
import MacinityCore

let guardianGibibyte: Int64 = 1_073_741_824

/// How urgently the startup volume needs attention.
public enum DiskPressure: Int, Comparable, Sendable {
  case healthy
  case low
  case critical

  public static func < (lhs: DiskPressure, rhs: DiskPressure) -> Bool { lhs.rawValue < rhs.rawValue }

  /// Free space below 5 GiB or 2% is critical; below 20 GiB or 5% is low.
  public static func evaluate(freeBytes: Int64, totalBytes: Int64) -> DiskPressure {
    guard totalBytes > 0 else { return .healthy }
    let free = max(freeBytes, 0)
    let fraction = Double(free) / Double(totalBytes)
    if free < 5 * guardianGibibyte || fraction < 0.02 { return .critical }
    if free < 20 * guardianGibibyte || fraction < 0.05 { return .low }
    return .healthy
  }

  public var title: String {
    switch self {
    case .healthy: "Ổ đĩa ổn định"
    case .low: "Dung lượng trống đang thấp"
    case .critical: "Ổ đĩa gần đầy"
    }
  }

  var symbol: String {
    switch self {
    case .healthy: "checkmark.shield"
    case .low: "exclamationmark.triangle"
    case .critical: "exclamationmark.octagon"
    }
  }
}

/// Cloud storage providers whose local folder can hold a full offline mirror.
enum CloudProvider: String, CaseIterable, Sendable {
  case googleDrive
  case oneDrive
  case dropbox
  case box
  case iCloudDrive

  /// Matches a folder name from `~/Library/CloudStorage`. Unknown providers (for example a
  /// phone mounted by a file-transfer app) return nil and are never scanned.
  static func detect(folderName name: String) -> CloudProvider? {
    let lowered = name.lowercased()
    if lowered.hasPrefix("googledrive") { return .googleDrive }
    if lowered.hasPrefix("onedrive") { return .oneDrive }
    if lowered.hasPrefix("dropbox") { return .dropbox }
    if lowered.hasPrefix("box-") || lowered == "box" { return .box }
    return nil
  }

  var displayName: String {
    switch self {
    case .googleDrive: "Google Drive"
    case .oneDrive: "OneDrive"
    case .dropbox: "Dropbox"
    case .box: "Box"
    case .iCloudDrive: "iCloud Drive"
    }
  }

  /// How to free the space without deleting anything from the cloud.
  var advice: String {
    switch self {
    case .googleDrive:
      "Mở Google Drive › Tùy chọn › chuyển sang “Truyền trực tuyến tệp”, hoặc nhấp chuột phải thư mục và chọn “Chỉ trực tuyến”. Đừng xóa tệp trong thư mục này vì sẽ xóa cả trên cloud."
    case .oneDrive:
      "Bật “Files On-Demand”, hoặc nhấp chuột phải thư mục và chọn “Free up space”. Đừng xóa tệp trong thư mục này vì sẽ xóa cả trên cloud."
    case .dropbox:
      "Dùng Smart Sync: nhấp chuột phải thư mục và chọn “Online-only”. Đừng xóa tệp trong thư mục này vì sẽ xóa cả trên cloud."
    case .box:
      "Dùng Box Drive: nhấp chuột phải thư mục và chọn “Free up space”. Đừng xóa tệp trong thư mục này vì sẽ xóa cả trên cloud."
    case .iCloudDrive:
      "Bật “Tối ưu hóa dung lượng Mac” trong Cài đặt hệ thống › Apple ID › iCloud, hoặc chọn “Remove Download” cho thư mục lớn."
    }
  }
}

struct CloudMirrorFinding: Identifiable, Sendable, Equatable {
  let provider: CloudProvider
  let url: URL
  /// Bytes physically stored on this Mac. Online-only (dataless) files count as zero.
  let localBytes: Int64

  var id: String { url.path }
}

private struct LinkIdentity: Hashable {
  let device: Int64
  let inode: UInt64
}

/// Finds cloud folders that keep a large offline copy on disk.
struct CloudMirrorDetector: Sendable {
  let homeURL: URL

  init(homeURL: URL = FileManager.default.homeDirectoryForCurrentUser) {
    self.homeURL = homeURL.standardizedFileURL
  }

  func roots() -> [(provider: CloudProvider, url: URL)] {
    let manager = FileManager()
    var found: [(CloudProvider, URL)] = []
    let cloudStorage = homeURL.appendingPathComponent("Library/CloudStorage", isDirectory: true)
    let children =
      (try? manager.contentsOfDirectory(
        at: cloudStorage, includingPropertiesForKeys: [.isDirectoryKey], options: [])) ?? []
    for child in children {
      guard let provider = CloudProvider.detect(folderName: child.lastPathComponent),
        (try? child.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true
      else { continue }
      found.append((provider, child))
    }
    let icloud = homeURL.appendingPathComponent(
      "Library/Mobile Documents/com~apple~CloudDocs", isDirectory: true)
    if manager.fileExists(atPath: icloud.path) { found.append((.iCloudDrive, icloud)) }
    return found
  }

  /// Bytes of real data stored under `root`. Cloud-only placeholders occupy no blocks, so
  /// summing `st_blocks` counts only what is actually on this disk.
  ///
  /// Uses `fts` (the same walker as `du`) because per-file `URLResourceValues` is far too slow
  /// for a mirrored cloud drive with hundreds of thousands of files.
  func materializedBytes(at root: URL) -> Int64 {
    guard let cPath = strdup(root.path) else { return 0 }
    defer { free(cPath) }
    var paths: [UnsafeMutablePointer<CChar>?] = [cPath, nil]
    guard let stream = fts_open(&paths, FTS_PHYSICAL | FTS_NOCHDIR, nil) else { return 0 }
    defer { fts_close(stream) }
    var total: Int64 = 0
    var visited = 0
    // Hard-linked files share their blocks, so each (device, inode) is counted once, as `du`
    // does. Only multi-link files are tracked, which keeps memory small on large trees.
    var seenLinks = Set<LinkIdentity>()
    while let entry = fts_read(stream) {
      visited += 1
      if visited % 4096 == 0, Task.isCancelled { break }
      // Symbolic links are never followed (FTS_PHYSICAL); only regular files are counted.
      guard Int32(entry.pointee.fts_info) == FTS_F, let info = entry.pointee.fts_statp else {
        continue
      }
      if info.pointee.st_nlink > 1 {
        let identity = LinkIdentity(device: Int64(info.pointee.st_dev), inode: UInt64(info.pointee.st_ino))
        guard seenLinks.insert(identity).inserted else { continue }
      }
      total += Int64(info.pointee.st_blocks) * 512
    }
    return total
  }

  func scan(minimumBytes: Int64 = 2 * guardianGibibyte) -> [CloudMirrorFinding] {
    roots()
      .map { CloudMirrorFinding(provider: $0.provider, url: $0.url, localBytes: materializedBytes(at: $0.url)) }
      .filter { $0.localBytes >= minimumBytes }
      .sorted { $0.localBytes > $1.localBytes }
  }
}

struct GuardianReport: Sendable {
  let freeBytes: Int64
  let totalBytes: Int64
  let cloudMirrors: [CloudMirrorFinding]
  /// Safe, rebuildable caches Quick Clean can move to the Trash.
  let reclaimableBytes: Int64
  /// Everything currently in the Trash (already removed, but still using space).
  let trashBytes: Int64
  let generatedAt: Date
  /// Space macOS counts as available because it can reclaim it itself (caches, old local
  /// snapshots). It is not free yet: `freeBytes` already includes it.
  var purgeableBytes: Int64 = 0
  var localSnapshots: [LocalSnapshot] = []
  var devVMs: [DevVMFinding] = []

  var pressure: DiskPressure { DiskPressure.evaluate(freeBytes: freeBytes, totalBytes: totalBytes) }
  var usedBytes: Int64 { max(0, totalBytes - freeBytes) }
}

enum GuardianAction: Sendable, Equatable {
  case cloudMirror(CloudMirrorFinding)
  case quickClean
  case emptyTrash
  case localSnapshots([LocalSnapshot])
  case devVM(DevVMFinding)
}

struct GuardianRecommendation: Identifiable, Sendable, Equatable {
  let id: String
  let title: String
  let detail: String
  /// Space this step can free, when known.
  let bytes: Int64
  let action: GuardianAction
}

enum GuardianAdvisor {
  /// Orders the steps so the one that frees the most space comes first.
  static func recommendations(for report: GuardianReport) -> [GuardianRecommendation] {
    var items: [GuardianRecommendation] = []
    for mirror in report.cloudMirrors {
      items.append(
        GuardianRecommendation(
          id: "cloud:\(mirror.url.path)",
          title: "\(mirror.provider.displayName) đang lưu bản sao đầy đủ trên máy",
          detail: mirror.provider.advice, bytes: mirror.localBytes, action: .cloudMirror(mirror)))
    }
    if report.reclaimableBytes > 0 {
      items.append(
        GuardianRecommendation(
          id: "quick-clean", title: "Cache có thể tạo lại",
          detail: "Dọn nhanh chuyển các mục an toàn vào Trash; có thể hoàn tác.",
          bytes: report.reclaimableBytes, action: .quickClean))
    }
    if report.trashBytes > 0 {
      items.append(
        GuardianRecommendation(
          id: "trash", title: "Thùng rác vẫn đang chiếm dung lượng",
          detail: "Tệp trong Thùng rác chỉ được giải phóng sau khi bạn dọn Thùng rác trong Finder.",
          bytes: report.trashBytes, action: .emptyTrash))
    }
    for vm in report.devVMs {
      items.append(
        GuardianRecommendation(
          id: "devvm:\(vm.name)", title: "Đĩa ảo \(vm.name) đang chiếm dung lượng",
          detail: vm.note, bytes: vm.bytes, action: .devVM(vm)))
    }
    if !report.localSnapshots.isEmpty {
      let count = report.localSnapshots.count
      items.append(
        GuardianRecommendation(
          id: "local-snapshots",
          title: "\(count) bản chụp Time Machine cục bộ trên máy",
          detail:
            "macOS tự xóa chúng khi cần chỗ và sau khoảng 24 giờ. Dung lượng của từng bản không được macOS cung cấp. Nếu bạn không có ổ sao lưu Time Machine, đây có thể là điểm khôi phục duy nhất — cân nhắc trước khi dọn.",
          bytes: 0, action: .localSnapshots(report.localSnapshots)))
    }
    return items.sorted { $0.bytes > $1.bytes }
  }
}

struct DiskGuardian: Sendable {
  let homeURL: URL

  init(homeURL: URL = FileManager.default.homeDirectoryForCurrentUser) {
    self.homeURL = homeURL.standardizedFileURL
  }

  /// Free space as macOS reports it for user data: includes purgeable space it can reclaim.
  func capacityDetail() -> (free: Int64, purgeable: Int64, total: Int64) {
    let keys: Set<URLResourceKey> = [
      .volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey,
      .volumeTotalCapacityKey,
    ]
    let values = try? homeURL.resourceValues(forKeys: keys)
    let available = values?.volumeAvailableCapacity.map(Int64.init)
    let free = values?.volumeAvailableCapacityForImportantUsage ?? available ?? 0
    let total = values?.volumeTotalCapacity.map(Int64.init) ?? 0
    return (free, DiskGuardian.purgeable(important: free, available: available), total)
  }

  func capacity() -> (free: Int64, total: Int64) {
    let detail = capacityDetail()
    return (detail.free, detail.total)
  }

  /// "Available for important usage" minus plain "available" is what macOS can reclaim itself.
  static func purgeable(important: Int64, available: Int64?) -> Int64 {
    guard let available else { return 0 }
    return max(0, important - available)
  }

  func report() async -> GuardianReport {
    let home = homeURL
    let cleaner = CleanerService(homeURL: home)
    let (free, purgeable, total) = capacityDetail()
    let mirrors = await Task.detached(priority: .utility) {
      CloudMirrorDetector(homeURL: home).scan()
    }.value
    let safeTargets = CleaningTarget.withoutNested(
      CleaningTarget.defaults.filter { $0.confidence == .safe })
    let reclaimable = await cleaner.scan(targets: safeTargets).reduce(Int64(0)) { $0 + $1.bytes }
    let trash =
      (try? cleaner.size(of: home.appendingPathComponent(".Trash", isDirectory: true))) ?? 0
    let vms = await Task.detached(priority: .utility) { DevVMDetector(homeURL: home).scan() }.value
    let snapshots = await LocalSnapshotReader.list()
    return GuardianReport(
      freeBytes: free, totalBytes: total, cloudMirrors: mirrors, reclaimableBytes: reclaimable,
      trashBytes: trash, generatedAt: Date(), purgeableBytes: purgeable, localSnapshots: snapshots,
      devVMs: vms)
  }
}

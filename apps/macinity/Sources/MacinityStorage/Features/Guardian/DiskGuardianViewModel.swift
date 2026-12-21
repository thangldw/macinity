import Foundation
import MacinityCore
import SwiftUI

@MainActor
final class DiskGuardianViewModel: ObservableObject {
  @Published private(set) var report: GuardianReport?
  @Published private(set) var isScanning = false
  @Published private(set) var isEvicting = false
  @Published private(set) var evictionMessage: String?

  private let guardian: DiskGuardian
  private let activityLedger = ActivityLedger()

  init(guardian: DiskGuardian = DiskGuardian()) {
    self.guardian = guardian
  }

  var recommendations: [GuardianRecommendation] {
    report.map(GuardianAdvisor.recommendations(for:)) ?? []
  }

  /// Total the listed steps could free, without counting the same bytes twice.
  var potentialBytes: Int64 { recommendations.reduce(0) { $0 + $1.bytes } }

  func scan() {
    guard !isScanning else { return }
    isScanning = true
    ScanActivityRegistry.shared.begin()
    let guardian = self.guardian
    Task {
      let result = await guardian.report()
      report = result
      isScanning = false
      ScanActivityRegistry.shared.end()
    }
  }

  /// Drops the local copy of iCloud Drive files that iCloud already holds. Files stay in
  /// iCloud and download again when opened. Only available for iCloud Drive: macOS gives other
  /// apps no way to do this for Google Drive, OneDrive or Dropbox.
  func makeICloudOnlineOnly(_ finding: CloudMirrorFinding) {
    guard finding.provider == .iCloudDrive, !isEvicting else { return }
    isEvicting = true
    evictionMessage = "Đang gỡ bản tải về trên máy…"
    ScanActivityRegistry.shared.begin()
    let ledger = activityLedger
    Task {
      let outcome = await Task.detached(priority: .utility) { () -> Result<CloudEvictionResult, Error> in
        Result { try CloudEvictor().evictAll(in: finding.url) }
      }.value
      switch outcome {
      case .success(let result):
        var message =
          "Đã gỡ \(result.evicted) tệp khỏi máy, giải phóng khoảng \(ByteCount.string(result.freedBytes)). Tệp vẫn nằm trên iCloud và sẽ tải lại khi bạn mở."
        if result.skippedNotUploaded > 0 {
          message += " Bỏ qua \(result.skippedNotUploaded) tệp chưa tải lên xong."
        }
        if !result.errors.isEmpty { message += " \(result.errors.count) tệp gặp lỗi." }
        evictionMessage = message
        try? ledger.append(
          ActivityEntry(
            kind: .cleanup, status: result.errors.isEmpty ? .succeeded : .failed,
            paths: [finding.url.path], affectedBytes: result.freedBytes, recoverable: true,
            errors: result.errors))
      case .failure(let error):
        evictionMessage = "Không thể gỡ bản tải về: \(error.localizedDescription)"
      }
      isEvicting = false
      ScanActivityRegistry.shared.end()
      scan()
    }
  }
}

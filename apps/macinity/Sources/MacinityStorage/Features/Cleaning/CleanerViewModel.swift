import Foundation
import MacinityCore
import SwiftUI

struct TargetRow: Identifiable {
  let target: CleaningTarget
  var bytes: Int64 = 0
  var issue: String?
  var isSelected: Bool

  var id: String { target.id }
}

@MainActor
final class CleanerViewModel: ObservableObject {
  @Published var rows = CleaningTarget.defaults.map {
    TargetRow(target: $0, isSelected: $0.isSelectedByDefault)
  }
  @Published var isWorking = false
  @Published var hasScanned = false
  @Published var status = "Sẵn sàng quét các tệp có thể dọn dẹp"
  @Published var cleanupSummary: String?
  @Published var errorDetails: String?
  /// Items moved to the Trash by this session that still occupy disk space.
  @Published var pendingTrashMoves: [TrashMoveRecord] = []
  /// Markdown from the last dry run; nil when none has been made.
  @Published var dryRunReport: String?

  private let service: CleanerService
  private let history = HistoryStore()
  private let activityLedger = ActivityLedger()

  init(service: CleanerService = CleanerService()) {
    self.service = service
  }

  var selectedBytes: Int64 {
    let selected = rows.filter(\.isSelected)
    let counted = Set(CleaningTarget.withoutNested(selected.map(\.target)).map(\.id))
    return selected.filter { counted.contains($0.id) }.reduce(0) { $0 + $1.bytes }
  }

  var selectedCount: Int { rows.filter(\.isSelected).count }

  /// Bytes still held in the Trash by items this app moved there.
  var pendingTrashBytes: Int64 { pendingTrashMoves.reduce(0) { $0 + $1.bytes } }

  func scan(resetSummary: Bool = true) {
    guard !isWorking else { return }
    isWorking = true
    if resetSummary { cleanupSummary = nil }
    errorDetails = nil
    status = "Đang quét…"
    ScanActivityRegistry.shared.begin()
    let targets = rows.map(\.target)

    Task {
      let results = await service.scan(targets: targets)
      for result in results {
        guard let index = rows.firstIndex(where: { $0.id == result.id }) else { continue }
        rows[index].bytes = result.bytes
        rows[index].issue = result.issue
      }
      hasScanned = true
      ScanActivityRegistry.shared.end()
      isWorking = false
      status = "Đã quét xong • Đã chọn \(ByteCount.string(selectedBytes))"
    }
  }

  /// Dry run: shows exactly what Clean would touch for the selected categories, changes nothing.
  func previewSelected() {
    guard !isWorking else { return }
    let selected = CleaningTarget.withoutNested(rows.filter(\.isSelected).map(\.target))
    guard !selected.isEmpty else { return }
    isWorking = true
    status = "Đang chạy thử…"
    let service = self.service
    let home = service.homeURL
    Task {
      var previews: [CleanupPreview] = []
      for target in selected {
        previews.append(await Task.detached { service.preview(target: target) }.value)
      }
      dryRunReport = ReportText.cleanupMarkdown(previews, generatedAt: Date(), home: home)
      status = "Chạy thử xong • Chưa có gì bị thay đổi"
      isWorking = false
    }
  }

  func cleanSelected() {
    guard !isWorking else { return }
    let selected = rows.filter(\.isSelected).map(\.target)
    guard !selected.isEmpty else { return }
    isWorking = true
    errorDetails = nil
    status = "Đang dọn dẹp…"
    let service = self.service
    let history = self.history
    let activityLedger = self.activityLedger

    Task {
      var results: [CleanupResult] = []
      for target in selected {
        results.append(await Task.detached { service.clean(target: target) }.value)
      }
      let affected = results.reduce(Int64(0)) { $0 + $1.affectedBytes }
      let removed = results.reduce(0) { $0 + $1.removedItems }
      let errors = results.flatMap { result in
        result.errors.map { "\(result.target.name): \($0)" }
      }
      let moves = results.flatMap(\.moves)
      let fullyRecoverable = results.allSatisfy(\.recoverable)
      pendingTrashMoves += moves
      let canonicalPaths = selected.compactMap { try? service.validatedURL(for: $0).path }
      cleanupSummary =
        fullyRecoverable
        ? "Đã chuyển \(ByteCount.string(affected)) từ \(removed) mục vào Trash. Dung lượng chỉ được giải phóng sau khi xóa hẳn."
        : "Đã xử lý \(ByteCount.string(affected)) từ \(removed) mục."
      if !errors.isEmpty {
        errorDetails = errors.joined(separator: "\n")
      }
      history.record(
        action: "Dọn nhanh", paths: canonicalPaths, bytes: affected,
        recoverable: fullyRecoverable,
        note: fullyRecoverable
          ? "Đã chuyển nội dung đã xác nhận vào Trash"
          : "Đã xóa nội dung đã xác nhận; mục trong Trash không thể khôi phục",
        moves: moves)
      try? activityLedger.append(
        ActivityEntry(
          kind: .cleanup, status: errors.isEmpty ? .succeeded : .failed,
          paths: canonicalPaths, affectedBytes: affected, recoverable: fullyRecoverable,
          errors: errors))
      isWorking = false
      scan(resetSummary: false)
    }
  }
  /// Permanently deletes the items this session moved to the Trash so the space is freed now.
  func purgePendingTrash() {
    guard !isWorking, !pendingTrashMoves.isEmpty else { return }
    isWorking = true
    errorDetails = nil
    status = "Đang xóa hẳn…"
    let service = self.service
    let moves = pendingTrashMoves
    let history = self.history
    let activityLedger = self.activityLedger

    Task {
      let outcome = await Task.detached { service.purge(moves: moves) }.value
      let purgedIDs = Set(outcome.purged.map(\.id))
      pendingTrashMoves.removeAll { purgedIDs.contains($0.id) }
      cleanupSummary = "Đã xóa hẳn \(ByteCount.string(outcome.freedBytes)) và giải phóng dung lượng."
      if !outcome.errors.isEmpty { errorDetails = outcome.errors.joined(separator: "\n") }
      let paths = outcome.purged.map(\.trashPath)
      history.record(
        action: "Xóa hẳn", paths: paths, bytes: outcome.freedBytes, recoverable: false,
        note: "Đã xóa vĩnh viễn các mục do Macinity chuyển vào Trash; không thể khôi phục")
      try? activityLedger.append(
        ActivityEntry(
          kind: .cleanup, status: outcome.errors.isEmpty ? .succeeded : .failed,
          paths: paths, affectedBytes: outcome.freedBytes, recoverable: false,
          errors: outcome.errors))
      isWorking = false
      scan(resetSummary: false)
    }
  }
}

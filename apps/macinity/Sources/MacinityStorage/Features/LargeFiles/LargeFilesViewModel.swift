import AppKit
import Foundation
import MacinityCore
import SwiftUI

@MainActor
final class LargeFilesViewModel: ObservableObject {
  enum Location: String, CaseIterable, Identifiable {
    case downloads = "Downloads", documents = "Documents", desktop = "Desktop", movies = "Movies"
    var id: String { rawValue }
    var url: URL {
      FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(rawValue)
    }
  }

  @Published var location: Location = .downloads {
    didSet { if oldValue != location { reset() } }
  }
  @Published var minimumMegabytes = 100 {
    didSet { if oldValue != minimumMegabytes { reset() } }
  }
  @Published var unusedForDays = 90 {
    didSet { if oldValue != unusedForDays { reset() } }
  }
  @Published private(set) var result: LargeFileScanResult?
  @Published private(set) var isScanning = false
  @Published private(set) var isTrashing = false
  @Published var selectedPaths: Set<String> = []
  @Published private(set) var summary: String?
  @Published private(set) var errorMessage: String?

  private let finder = LargeFileFinder()
  private let history = HistoryStore()
  private let activityLedger = ActivityLedger()
  private var task: Task<Void, Never>?
  private var cancellation = ScanCancellation()

  var criteria: LargeFileCriteria {
    LargeFileCriteria(
      minimumBytes: Int64(minimumMegabytes) * 1_048_576, unusedForDays: unusedForDays)
  }
  var selectedFiles: [LargeFile] {
    result?.files.filter { selectedPaths.contains($0.url.path) } ?? []
  }
  var selectedBytes: Int64 { selectedFiles.reduce(0) { $0 + $1.bytes } }

  func binding(for file: LargeFile) -> Binding<Bool> {
    Binding(
      get: { self.selectedPaths.contains(file.url.path) },
      set: { on in
        if on { self.selectedPaths.insert(file.url.path) } else { self.selectedPaths.remove(file.url.path) }
      })
  }

  private func reset() {
    stop()
    result = nil
    selectedPaths = []
    summary = nil
    isScanning = false
  }

  func scan() {
    stop()
    isScanning = true
    summary = nil
    errorMessage = nil
    selectedPaths = []
    let root = location.url
    let criteria = self.criteria
    let finder = self.finder
    let cancellation = ScanCancellation()
    self.cancellation = cancellation
    ScanActivityRegistry.shared.begin()
    task = Task {
      let value = await Task.detached(priority: .utility) {
        finder.scan(root: root, criteria: criteria, isCancelled: { cancellation.isCancelled })
      }.value
      // A superseded scan must not touch the state of the scan that replaced it.
      if !Task.isCancelled {
        result = value
        isScanning = false
      }
      ScanActivityRegistry.shared.end()
    }
  }

  func cancel() { cancellation.cancel() }

  private func stop() {
    cancellation.cancel()
    task?.cancel()
  }

  func trashSelected() {
    let files = selectedFiles
    guard !files.isEmpty, !isTrashing else { return }
    isTrashing = true
    let finder = self.finder
    let root = location.url
    let history = self.history
    let ledger = self.activityLedger
    Task {
      let outcome = await Task.detached { finder.moveToTrash(files: files, within: root) }.value
      let message = String(
        format: L10n.text("Moved %lld files (%@) to the Trash. You can restore them from there."),
        outcome.movedCount, ByteCount.string(outcome.movedBytes))
      history.record(
        action: "Large and old files", paths: files.map { $0.url.path }, bytes: outcome.movedBytes,
        recoverable: true, note: "Moved to the Trash", moves: outcome.moves)
      try? ledger.append(
        ActivityEntry(
          kind: .cleanup, status: outcome.errors.isEmpty ? .succeeded : .failed,
          paths: files.map { $0.url.path }, affectedBytes: outcome.movedBytes,
          recoverable: !outcome.moves.isEmpty, errors: outcome.errors))
      if !outcome.errors.isEmpty { errorMessage = outcome.errors.joined(separator: "\n") }
      isTrashing = false
      scan()
      summary = message  // scan() clears it, so set it afterwards
    }
  }

  func reveal(_ url: URL) { NSWorkspace.shared.activateFileViewerSelecting([url]) }
}

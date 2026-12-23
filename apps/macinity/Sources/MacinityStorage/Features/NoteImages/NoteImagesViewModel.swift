import AppKit
import Foundation
import MacinityCore
import SwiftUI

@MainActor
final class NoteImagesViewModel: ObservableObject {
  enum Location: String, CaseIterable, Identifiable {
    case pictures = "Pictures", desktop = "Desktop", downloads = "Downloads", documents = "Documents"
    var id: String { rawValue }
    var url: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(rawValue) }
  }

  @Published var location: Location = .downloads {
    didSet { if oldValue != location { reset() } }
  }
  @Published var filter: NoteImageKind?
  @Published var query = ""
  @Published private(set) var result: NoteImageScanResult?
  @Published private(set) var isScanning = false
  @Published private(set) var isTrashing = false
  @Published var selectedPaths: Set<String> = []
  @Published private(set) var summary: String?
  @Published private(set) var errorMessage: String?

  private let finder = NoteImageFinder()
  private let history = HistoryStore()
  private let activityLedger = ActivityLedger()
  private var task: Task<Void, Never>?
  private var cancellation = ScanCancellation()

  var visible: [NoteImage] {
    let text = query.trimmingCharacters(in: .whitespaces).lowercased()
    return (result?.images ?? []).filter { image in
      (filter == nil || image.kinds.contains(filter!))
        && (text.isEmpty || image.text.lowercased().contains(text)
          || image.url.lastPathComponent.lowercased().contains(text))
    }
  }
  var selectedImages: [NoteImage] { (result?.images ?? []).filter { selectedPaths.contains($0.url.path) } }
  var selectedBytes: Int64 { selectedImages.reduce(0) { $0 + $1.bytes } }

  func binding(for image: NoteImage) -> Binding<Bool> {
    Binding(
      get: { self.selectedPaths.contains(image.url.path) },
      set: { on in
        if on { self.selectedPaths.insert(image.url.path) } else { self.selectedPaths.remove(image.url.path) }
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
    let finder = self.finder
    let cancellation = ScanCancellation()
    self.cancellation = cancellation
    ScanActivityRegistry.shared.begin()
    task = Task {
      let value = await Task.detached(priority: .utility) {
        finder.scan(root: root, isCancelled: { cancellation.isCancelled })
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
    let images = selectedImages
    guard !images.isEmpty, !isTrashing else { return }
    isTrashing = true
    let finder = self.finder
    let root = location.url
    let history = self.history
    let ledger = self.activityLedger
    Task {
      let outcome = await Task.detached { finder.moveToTrash(images: images, within: root) }.value
      let message = String(
        format: L10n.text("Moved %lld files (%@) to the Trash. You can restore them from there."),
        outcome.movedCount, ByteCount.string(outcome.movedBytes))
      history.record(
        action: "Notes and screenshots", paths: images.map { $0.url.path }, bytes: outcome.movedBytes,
        recoverable: true, note: "Moved to the Trash", moves: outcome.moves)
      try? ledger.append(
        ActivityEntry(
          kind: .cleanup, status: outcome.errors.isEmpty ? .succeeded : .failed,
          paths: images.map { $0.url.path }, affectedBytes: outcome.movedBytes,
          recoverable: !outcome.moves.isEmpty, errors: outcome.errors))
      if !outcome.errors.isEmpty { errorMessage = outcome.errors.joined(separator: "\n") }
      isTrashing = false
      scan()
      summary = message
    }
  }

  func reveal(_ url: URL) { NSWorkspace.shared.activateFileViewerSelecting([url]) }
  func open(_ url: URL) { NSWorkspace.shared.open(url) }
}

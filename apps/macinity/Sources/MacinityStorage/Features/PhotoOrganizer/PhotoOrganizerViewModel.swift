import AppKit
import Foundation
import MacinityCore
import SwiftUI

@MainActor
final class PhotoOrganizerViewModel: ObservableObject {
  @Published var location: ScanFolder = .pictures { didSet { if oldValue != location { reset() } } }
  @Published var mode: OrganizeDateMode = .taken { didSet { if oldValue != mode { reset() } } }
  @Published var includeSubfolders = false { didSet { if oldValue != includeSubfolders { reset() } } }
  @Published private(set) var plan: OrganizePlan?
  @Published private(set) var isWorking = false
  /// Files are being moved: unlike a preview, this must not be interrupted or re-targeted.
  @Published private(set) var isMoving = false
  @Published private(set) var summary: String?
  @Published private(set) var errorMessage: String?
  @Published private(set) var lastJournal: OrganizeJournal?

  private let ledger = ActivityLedger()
  private var task: Task<Void, Never>?
  private var cancellation = ScanCancellation()

  init() { lastJournal = PhotoOrganizer.latestJournal() }

  private func stop() {
    cancellation.cancel()
    task?.cancel()
  }

  private func reset() { stop(); plan = nil; summary = nil; isWorking = false }

  func preview() {
    stop()
    let cancellation = ScanCancellation()
    self.cancellation = cancellation
    isWorking = true
    summary = nil
    errorMessage = nil
    let root = location.url, mode = self.mode, sub = includeSubfolders
    task = Task {
      let value = await Task.detached(priority: .utility) { () -> OrganizePlan in
        let list = await PhotoOrganizer.addingVideoDates(
          PhotoOrganizer.candidates(in: root, includeSubfolders: sub, isCancelled: { cancellation.isCancelled }))
        return PhotoOrganizer.plan(
          candidates: list, root: root, mode: mode,
          fileExists: { FileManager.default.fileExists(atPath: $0.path) })
      }.value
      if !Task.isCancelled {
        plan = value
        isWorking = false
      }
    }
  }

  func cancelPreview() { if !isMoving { reset() } }

  func apply() {
    guard let plan, !plan.moves.isEmpty, !isWorking else { return }
    isWorking = true
    isMoving = true
    let root = location.url
    let ledger = self.ledger
    Task {
      let result = await Task.detached { PhotoOrganizer.apply(plan: plan, root: root) }.value
      let message = String(
        format: L10n.text("Sorted %lld photos into month folders. You can undo this."), result.moved)
      try? ledger.append(
        ActivityEntry(
          kind: .migration, status: result.errors.isEmpty ? .succeeded : .failed,
          paths: plan.moves.prefix(200).map { $0.source.path }, affectedBytes: 0,
          recoverable: result.journalID != nil, errors: result.errors))
      if !result.errors.isEmpty { errorMessage = result.errors.prefix(5).joined(separator: "\n") }
      lastJournal = PhotoOrganizer.latestJournal()
      self.plan = nil
      isWorking = false
      isMoving = false
      summary = message
    }
  }

  func undoLast() {
    guard let journal = lastJournal, !isWorking else { return }
    isWorking = true
    isMoving = true
    Task {
      let result = await Task.detached { PhotoOrganizer.undo(journal) }.value
      summary = String(format: L10n.text("Restored %lld photos to their original folders."), result.restored)
      errorMessage = result.errors.isEmpty ? nil : result.errors.prefix(5).joined(separator: "\n")
      lastJournal = PhotoOrganizer.latestJournal()
      plan = nil
      isWorking = false
      isMoving = false
    }
  }
}

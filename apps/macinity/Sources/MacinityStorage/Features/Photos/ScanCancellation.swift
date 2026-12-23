import Foundation

/// Cancel flag shared with detached work and `concurrentPerform` threads. `Task.isCancelled`
/// does not reach either: detached tasks do not inherit it and plain threads have no task.
final class ScanCancellation: @unchecked Sendable {
  private let lock = NSLock()
  private var cancelled = false
  var isCancelled: Bool { lock.withLock { cancelled } }
  func cancel() { lock.withLock { cancelled = true } }
}

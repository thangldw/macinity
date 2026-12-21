import Foundation
import MacinityCore

struct PreviewItem: Sendable, Equatable {
  let name: String
  let bytes: Int64
}

/// What a cleanup would do, computed without touching anything.
struct CleanupPreview: Sendable, Equatable {
  let target: CleaningTarget
  let items: [PreviewItem]
  /// True when the items would be deleted for good rather than moved to the Trash.
  let permanent: Bool
  let issues: [String]

  var totalBytes: Int64 { items.reduce(0) { $0 + $1.bytes } }
}

extension CleanerService {
  /// Dry run of `clean(target:)`: same path validation and the same item selection, but nothing
  /// is moved or deleted.
  func preview(target: CleaningTarget) -> CleanupPreview {
    do {
      let root = try url(for: target)
      let permanent = target.relativePath == ".Trash" || removalMethod != .trash
      guard FileManager.default.fileExists(atPath: root.path) else {
        return CleanupPreview(target: target, items: [], permanent: permanent, issues: [])
      }
      let children = try FileManager.default.contentsOfDirectory(
        at: root, includingPropertiesForKeys: nil, options: [])
      var items: [PreviewItem] = []
      var issues: [String] = []
      for child in children {
        do {
          let validated = try PathSafetyPolicy.validate(candidate: child, allowedRoots: [root])
          items.append(
            PreviewItem(name: child.lastPathComponent, bytes: (try? size(of: validated)) ?? 0))
        } catch {
          issues.append("\(child.lastPathComponent): \(error.localizedDescription)")
        }
      }
      items.sort { $0.bytes != $1.bytes ? $0.bytes > $1.bytes : $0.name < $1.name }
      return CleanupPreview(target: target, items: items, permanent: permanent, issues: issues)
    } catch {
      return CleanupPreview(
        target: target, items: [], permanent: false, issues: [error.localizedDescription])
    }
  }
}

enum ReportText {
  /// Keeps reports shareable: the user's home folder becomes `~`, and no user name appears.
  static func redact(_ text: String, home: URL) -> String {
    var result = text
    let path = home.standardizedFileURL.path
    if !path.isEmpty, path != "/" { result = result.replacingOccurrences(of: path, with: "~") }
    // Cloud folders are named after the account (GoogleDrive-name@example.com), which is personal.
    result = result.replacingOccurrences(
      of: #"(GoogleDrive|OneDrive|Dropbox|Box)-[^/\s"]+"#, with: "$1-<account>",
      options: .regularExpression)
    return result
  }

  static func cleanupMarkdown(
    _ previews: [CleanupPreview], generatedAt: Date, home: URL, maximumItemsPerTarget: Int = 8
  ) -> String {
    let total = previews.reduce(Int64(0)) { $0 + $1.totalBytes }
    var lines = [
      "# Macinity cleanup preview (dry run)", "",
      "Generated: \(ISO8601DateFormatter().string(from: generatedAt))",
      "Nothing was moved or deleted.", "",
      "Would affect **\(ByteCount.string(total))** across \(previews.count) categories.", "",
    ]
    for preview in previews {
      lines.append(
        "## \(preview.target.name) — \(ByteCount.string(preview.totalBytes)), \(preview.items.count) items"
      )
      lines.append(
        preview.permanent
          ? "- Would be **deleted permanently** (cannot be restored)."
          : "- Would be moved to the Trash; space is freed only after the Trash is emptied.")
      for item in preview.items.prefix(maximumItemsPerTarget) {
        lines.append("- \(item.name): \(ByteCount.string(item.bytes))")
      }
      if preview.items.count > maximumItemsPerTarget {
        lines.append("- … and \(preview.items.count - maximumItemsPerTarget) more")
      }
      for issue in preview.issues { lines.append("- Skipped: \(issue)") }
      lines.append("")
    }
    return redact(lines.joined(separator: "\n"), home: home)
  }

  static func guardianMarkdown(_ report: GuardianReport, home: URL) -> String {
    var lines = [
      "# Macinity disk report", "",
      "Generated: \(ISO8601DateFormatter().string(from: report.generatedAt))", "",
      "- Free: \(ByteCount.string(report.freeBytes)) of \(ByteCount.string(report.totalBytes)) (\(report.pressure.title))",
    ]
    if report.purgeableBytes > 0 {
      lines.append("- macOS can reclaim by itself: \(ByteCount.string(report.purgeableBytes))")
    }
    if report.trashBytes > 0 { lines.append("- In the Trash: \(ByteCount.string(report.trashBytes))") }
    if !report.localSnapshots.isEmpty {
      lines.append("- Local Time Machine snapshots: \(report.localSnapshots.count)")
    }
    lines += ["", "## What could free space", ""]
    let steps = GuardianAdvisor.recommendations(for: report)
    if steps.isEmpty { lines.append("Nothing needs action right now.") }
    for step in steps {
      let size = step.bytes > 0 ? " — \(ByteCount.string(step.bytes))" : ""
      lines.append("- **\(step.title)**\(size)")
    }
    for mirror in report.cloudMirrors {
      lines.append("")
      lines.append("Cloud folder: \(mirror.provider.displayName) at \(mirror.url.path)")
    }
    for vm in report.devVMs { lines.append("Container disk: \(vm.name) at \(vm.url.path)") }
    return redact(lines.joined(separator: "\n"), home: home)
  }
}

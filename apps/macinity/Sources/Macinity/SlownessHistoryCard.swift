import MacinityCore
import MacinityMonitoring
import SwiftUI

/// "Why is my Mac slow?" over time, from the opt-in minute-by-minute log.
struct SlownessHistoryCard: View {
  @ObservedObject var model: SlownessHistoryViewModel
  @State private var confirmClear = false

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(L10n.text("Slowness over time")).font(.title3.bold())
      Toggle(L10n.text("Record slow periods"), isOn: $model.enabled)
      Text(
        L10n.text(
          "Saves one small reading a minute on this Mac while Macinity is sampling: CPU, memory pressure, thermal state and the names of the busiest apps. No file names, paths or content. Kept for 7 days and never sent anywhere."
        )
      ).font(.caption).foregroundStyle(MacinityTheme.secondary)
        .fixedSize(horizontal: false, vertical: true)
      if let report = model.report, report.sampleCount > 0 {
        Text(
          "\(report.sampleCount) \(L10n.text("samples")) · \(report.slowSamples) \(L10n.text("slow minutes"))"
        ).font(.caption).monospacedDigit()
        ForEach(model.notes) { note in
          VStack(alignment: .leading, spacing: 2) {
            Label(
              L10n.text(note.title),
              systemImage: note.severity == .warning ? "exclamationmark.triangle" : "info.circle"
            ).fontWeight(.semibold)
            Text(L10n.text(note.detail)).font(.caption)
              .fixedSize(horizontal: false, vertical: true)
          }
        }
        Text(
          L10n.text(
            "A busy app at a slow moment is a lead, not proof it caused the slowdown. Normal macOS jobs such as Spotlight are labelled as such."
          )
        ).font(.caption).foregroundStyle(MacinityTheme.secondary)
      } else if model.enabled {
        Text(L10n.text("Recording has started. Findings appear after about 20 minutes."))
          .foregroundStyle(MacinityTheme.secondary)
      }
      if let status = model.status { Text(L10n.text(status)).font(.caption) }
      Button(L10n.text("Clear slowness history"), role: .destructive) { confirmClear = true }
        .disabled((model.report?.sampleCount ?? 0) == 0)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .macinitySurface()
    .task { await model.refresh() }
    .alert(L10n.text("Clear slowness history?"), isPresented: $confirmClear) {
      Button(L10n.text("Clear"), role: .destructive) { Task { await model.clear() } }
      Button(L10n.text("Cancel"), role: .cancel) {}
    } message: {
      Text(L10n.text("This removes the recorded readings from this Mac."))
    }
  }
}

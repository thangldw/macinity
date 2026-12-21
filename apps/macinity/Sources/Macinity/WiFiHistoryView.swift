import MacinityCore
import MacinityMonitoring
import SwiftUI

struct WiFiHistoryView: View {
  @ObservedObject var model: WiFiHistoryViewModel
  @State private var confirmClear = false

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      VStack(alignment: .leading, spacing: 8) {
        Toggle(L10n.text("Record Wi-Fi quality history"), isOn: $model.enabled)
        Text(
          L10n.text(
            "Saves one small reading a minute on this Mac while Macinity is sampling: signal, noise, link rate and whether Wi-Fi was connected. Network and router names are stored only as short hashes. Nothing leaves the Mac."
          )
        ).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        Picker(L10n.text("Period"), selection: $model.windowDays) {
          Text(L10n.text("Last 24 hours")).tag(1)
          Text(L10n.text("Last 7 days")).tag(7)
        }.pickerStyle(.segmented).frame(maxWidth: 320)
      }.macinitySurface()

      if let summary = model.summary, summary.sampleCount > 0 {
        statistics(summary)
        chart(summary)
        notesCard
      } else {
        Text(
          L10n.text(
            model.enabled
              ? "Recording has started. Readings appear here after a few minutes."
              : "Turn recording on to see how your Wi-Fi behaves over time.")
        ).foregroundStyle(.secondary).macinitySurface()
      }
      if let status = model.status { Text(L10n.text(status)).font(.caption) }
      HStack {
        Button(L10n.text("Clear Wi-Fi history"), role: .destructive) { confirmClear = true }
          .disabled(model.summary?.sampleCount ?? 0 == 0)
      }
    }
    .task { await model.refresh() }
    .alert(L10n.text("Clear Wi-Fi history?"), isPresented: $confirmClear) {
      Button(L10n.text("Clear"), role: .destructive) { Task { await model.clear() } }
      Button(L10n.text("Cancel"), role: .cancel) {}
    } message: {
      Text(L10n.text("This removes the recorded Wi-Fi readings from this Mac."))
    }
  }

  private func statistics(_ summary: WiFiHistorySummary) -> some View {
    let columns = [GridItem(.adaptive(minimum: 150), alignment: .leading)]
    return LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
      stat("Samples", "\(summary.sampleCount)")
      stat("Connected", percent(summary.connectedFraction))
      stat("Median signal", summary.medianRSSI.map { "\($0) dBm" } ?? "—")
      stat("Weakest signal", summary.minimumRSSI.map { "\($0) dBm" } ?? "—")
      stat("Time at weak signal", summary.weakFraction.map(percent) ?? "—")
      stat("Median link rate", summary.medianRateMbps.map { "\(Int($0)) Mbps" } ?? "—")
      stat("Drops", "\(summary.drops)")
      stat("Access point changes", "\(summary.roams)")
    }.macinitySurface()
  }

  private func stat(_ title: String, _ value: String) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(L10n.text(title)).font(.caption).foregroundStyle(.secondary)
      Text(value).font(.title3.monospacedDigit())
    }
  }

  private func percent(_ fraction: Double) -> String { "\(Int((fraction * 100).rounded()))%" }

  /// Hourly average signal. Taller bar = stronger signal; red marks hours with a disconnect.
  private func chart(_ summary: WiFiHistorySummary) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(L10n.text("Signal by hour")).font(.headline)
      HStack(alignment: .bottom, spacing: 2) {
        ForEach(summary.hourly) { bucket in
          let strength = bucket.averageRSSI.map { max(0.05, min(1, ($0 + 100) / 60)) } ?? 0.05
          Rectangle()
            .fill(bucket.disconnected > 0 ? Color.red : Color.accentColor)
            .opacity(bucket.averageRSSI == nil ? 0.3 : 1)
            .frame(height: 80 * strength)
            .help(
              bucket.start.formatted(date: .abbreviated, time: .shortened) + " · "
                + (bucket.averageRSSI.map { "\(Int($0.rounded())) dBm" } ?? "—"))
        }
      }.frame(height: 80, alignment: .bottom)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.text("Signal by hour"))
      Text(L10n.text("Hours with a disconnect are red. Gaps while the app was closed or the Mac asleep are not counted as drops."))
        .font(.caption).foregroundStyle(.secondary)
    }.macinitySurface()
  }

  private var notesCard: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text(L10n.text("What this means")).font(.headline)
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
    }.macinitySurface()
  }
}

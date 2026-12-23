import MacinityCore
import MacinityMonitoring
import MacinityStorage
import SwiftUI

@MainActor
final class HealthCheckViewModel: ObservableObject {
  @Published private(set) var checks: [SecurityCheck] = []
  @Published private(set) var battery: BatteryAdvice?
  @Published private(set) var isReading = false

  func refresh(records: [HealthRecord]) async {
    guard !isReading else { return }
    isReading = true
    defer { isReading = false }
    async let security = Task.detached(priority: .utility) { SecurityStatus.read() }.value
    async let health = Task.detached(priority: .utility) { try? BatteryHealthReport.read() }.value
    checks = await security
    let report = await health
    battery = BatteryAdvisor.advise(
      maximumCapacity: report?.maximumCapacity, cycles: BatteryDetails.read().cycles,
      condition: report?.condition, intervals: BatteryHistoryAnalysis.intervals(records))
  }
}

/// "Is my Mac all right?" — one answer at the top, then one sentence per topic.
struct HealthCheckView: View {
  @AppStorage(AppLanguage.storageKey) private var languageCode = AppLanguage.defaultLanguage
    .rawValue
  @ObservedObject var model: MonitoringViewModel
  let open: (MacinitySection) -> Void
  @StateObject private var checkup = HealthCheckViewModel()

  private var items: [HealthItem] {
    let reading = model.snapshot?.hardware.reading
    let disk = reading?.capacity.value.flatMap { capacity -> DiskPressure? in
      guard capacity.totalBytes > 0, capacity.availableBytes <= capacity.totalBytes else {
        return nil
      }
      return DiskPressure.evaluate(
        freeBytes: Int64(clamping: capacity.availableBytes),
        totalBytes: Int64(clamping: capacity.totalBytes))
    }
    var result = [
      HealthCheckup.disk(disk), HealthCheckup.protection(checkup.checks),
      HealthCheckup.speed(cpu: model.snapshot?.cpu.value, memory: reading?.pressure.value),
      HealthCheckup.heat(reading?.thermal.value),
    ]
    // Desktop Macs have no battery, so the question is left out rather than answered "unknown".
    if reading?.battery.availability != .unsupported {
      result.append(HealthCheckup.battery(checkup.battery))
    }
    return result
  }

  var body: some View {
    let _ = languageCode
    let items = items
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        headline(items)
        ForEach(items.sorted { $0.state > $1.state }) { item in
          HealthItemCard(item: item) { open(item.section) }
        }
        HStack(spacing: 10) {
          Button(L10n.text("Check again")) {
            Task { await checkup.refresh(records: model.health.archive.records) }
          }.disabled(checkup.isReading)
          if checkup.isReading { ProgressView().controlSize(.small) }
          if let snapshot = model.snapshot {
            (Text(L10n.text("Last reading") + " ") + Text(snapshot.time.wall, style: .time))
              .font(.caption).foregroundStyle(MacinityTheme.secondary)
          }
        }
        Text(L10n.text("Macinity only looks. It changes nothing on this page."))
          .font(.caption).foregroundStyle(MacinityTheme.secondary)
      }.padding(28).frame(maxWidth: 1000, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }.background(MacinityTheme.canvas)
      .environment(
        \.locale, AppLanguage(rawValue: languageCode)?.locale ?? AppLanguage.defaultLanguage.locale
      )
      .task { await checkup.refresh(records: model.health.archive.records) }
  }

  private func headline(_ items: [HealthItem]) -> some View {
    let summary = HealthCheckup.headline(
      items, checking: checkup.isReading || model.snapshot == nil)
    let colors = summary.state.colors
    return HStack(spacing: 18) {
      Text(summary.face).font(.system(size: 56)).accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 4) {
        Text(L10n.text(summary.title)).font(.system(size: 28, weight: .bold))
        Text(L10n.text(summary.detail)).foregroundStyle(MacinityTheme.secondary)
      }.fixedSize(horizontal: false, vertical: true)
      Spacer(minLength: 0)
    }
    .accessibilityElement(children: .combine)
    .macinityToneCard(fill: colors.fill, line: colors.line, padding: 22)
  }
}

struct HealthItemCard: View {
  let item: HealthItem
  /// Left out on the page the button would lead to.
  var open: (() -> Void)?

  var body: some View {
    HStack(spacing: 16) {
      Image(systemName: item.symbol).font(.system(size: 20, weight: .semibold))
        .foregroundStyle(item.state.colors.ink).frame(width: 46, height: 46)
        .background(item.state.colors.fill, in: RoundedRectangle(cornerRadius: 15))
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 3) {
        Text(L10n.text(item.title)).font(.callout).foregroundStyle(MacinityTheme.secondary)
        Text(L10n.text(item.answer)).font(.headline)
        if !item.advice.isEmpty { Text(L10n.text(item.advice)).font(.callout) }
      }.fixedSize(horizontal: false, vertical: true)
      Spacer(minLength: 12)
      // Symbol and colour together, so the state does not depend on colour alone.
      Image(systemName: item.state.symbol).font(.title3).foregroundStyle(item.state.colors.ink)
        .accessibilityLabel(L10n.text(item.state.label))
      if let open {
        Button(L10n.text(item.action), action: open)
          .buttonStyle(.bordered)
      }
    }.macinitySurface(padding: 16)
  }
}

extension HealthState {
  fileprivate var colors: (ink: Color, fill: Color, line: Color) {
    switch self {
    case .good: (MacinityTheme.positive, MacinityTheme.positiveFill, MacinityTheme.positiveLine)
    case .unknown: (MacinityTheme.info, MacinityTheme.infoFill, MacinityTheme.infoLine)
    case .attention: (MacinityTheme.caution, MacinityTheme.cautionFill, MacinityTheme.cautionLine)
    case .problem: (MacinityTheme.critical, MacinityTheme.criticalFill, MacinityTheme.criticalLine)
    }
  }
  fileprivate var symbol: String {
    switch self {
    case .good: "checkmark.circle.fill"
    case .unknown: "questionmark.circle"
    case .attention: "exclamationmark.triangle.fill"
    case .problem: "xmark.octagon.fill"
    }
  }
  fileprivate var label: String {
    switch self {
    case .good: "Good"
    case .unknown: "Not known"
    case .attention: "Worth a look"
    case .problem: "Needs attention"
    }
  }
}

/// Technical readings and caveats, folded away until asked for.
struct MacinityDetails<Content: View>: View {
  @State private var expanded = false
  @ViewBuilder let content: () -> Content
  var body: some View {
    DisclosureGroup(isExpanded: $expanded) {
      if expanded {
        VStack(alignment: .leading, spacing: 20, content: content)
          .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 14)
      }
    } label: {
      Text(L10n.text("Details for the curious")).font(.headline)
    }
  }
}

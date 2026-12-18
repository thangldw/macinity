import MacinityCore
import SwiftUI

struct HomeView: View {
  // L10n returns plain strings, so static page copy must observe language changes.
  @AppStorage(AppLanguage.storageKey) private var languageCode = AppLanguage.defaultLanguage
    .rawValue
  @ObservedObject var coordinator: MacinityCoordinator
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        MacinityPageHeader(title: L10n.text("Action Center"))
        MacIdentityStrip {
          coordinator.open(.section(.hardware))
        }
        ActionCenterView(coordinator: coordinator)
        MonitoringOverviewView(model: MacinityRuntime.shared.monitoring)
        VStack(alignment: .leading, spacing: 12) {
          HStack(spacing: 18) {
            Button(L10n.text("Change Timeline")) { coordinator.open(.section(.changes)) }
            Button(L10n.text("Recovery")) { coordinator.open(.section(.recovery)) }
          }
          Text(L10n.text("Runs locally. No telemetry. Nothing is deleted automatically."))
            .font(.caption).foregroundStyle(MacinityTheme.secondary)
        }.buttonStyle(.link)
      }.padding(28).frame(maxWidth: 1400, alignment: .leading)
    }.background(MacinityTheme.canvas)
      .environment(
        \.locale, AppLanguage(rawValue: languageCode)?.locale ?? AppLanguage.defaultLanguage.locale
      )
      .onAppear { coordinator.refreshSummaries() }
  }
}

/// Static system facts stay outside the per-sample observation tree.
private struct MacIdentityStrip: View {
  @AppStorage(AppLanguage.storageKey) private var languageCode = AppLanguage.defaultLanguage
    .rawValue
  let inspect: () -> Void
  private let system = ProcessInfo.processInfo

  var body: some View {
    // Sage hero banner. Tile opacity is capped so white captions keep 4.5:1 on the hero fill.
    ViewThatFits(in: .horizontal) {
      HStack(spacing: 24) {
        identity
        Spacer(minLength: 8)
        stats
        inspectButton
      }
      VStack(alignment: .leading, spacing: 16) {
        identity
        HStack(spacing: 12) { stats }
        inspectButton
      }
    }
    .padding(.horizontal, 28).padding(.vertical, 24)
    .background(MacinityTheme.hero, in: RoundedRectangle(cornerRadius: 28))
    .foregroundStyle(.white)
  }

  private var identity: some View {
    HStack(spacing: 20) {
      Image(systemName: "desktopcomputer").font(.system(size: 44, weight: .light))
        .accessibilityHidden(true)
      let version = system.operatingSystemVersion
      Text("macOS \(version.majorVersion).\(version.minorVersion).\(version.patchVersion)")
        .font(.title.weight(.bold))
    }
  }

  @ViewBuilder
  private var stats: some View {
    statTile(L10n.text("Installed memory"), value: Text(monitoringBytes(system.physicalMemory)))
    statTile(
      L10n.text("Logical processors"), value: Text(system.processorCount, format: .number))
  }

  private func statTile(_ title: String, value: Text) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(title).font(.caption.weight(.medium))
      value.font(.title3.weight(.bold))
    }
    .padding(.horizontal, 16).padding(.vertical, 10)
    .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 16))
    .accessibilityElement(children: .combine)
  }

  private var inspectButton: some View {
    Button(action: inspect) {
      Text(L10n.text("Inspect this Mac")).fontWeight(.semibold)
        .padding(.horizontal, 16).padding(.vertical, 9)
        .foregroundStyle(MacinityTheme.action)
        .background(Color.white, in: RoundedRectangle(cornerRadius: MacinityTheme.compactRadius))
        .contentShape(RoundedRectangle(cornerRadius: MacinityTheme.compactRadius))
    }
    .buttonStyle(.plain)
  }
}

import AppKit
import MacinityCore
import MacinityMonitoring
import SwiftUI

@MainActor
final class SecurityStatusViewModel: ObservableObject {
  @Published private(set) var checks: [SecurityCheck] = []
  @Published private(set) var isReading = false
  @Published private(set) var readAt: Date?

  func refresh() {
    guard !isReading else { return }
    isReading = true
    Task {
      let result = await Task.detached(priority: .utility) { SecurityStatus.read() }.value
      checks = result
      readAt = Date()
      isReading = false
    }
  }
}

struct SecurityStatusView: View {
  @AppStorage(AppLanguage.storageKey) private var languageCode = AppLanguage.defaultLanguage
    .rawValue
  @StateObject private var model = SecurityStatusViewModel()

  private let privacyPanes: [(title: String, url: String)] = [
    ("Camera", "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera"),
    ("Microphone", "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone"),
    ("Screen Recording", "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"),
    ("Full Disk Access", "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"),
    ("Accessibility", "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"),
  ]

  var body: some View {
    let _ = languageCode
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        MacinityPageHeader(title: L10n.text("Security"))
        Text(
          L10n.text(
            "A read-only summary of the protections macOS reports for this Mac. Macinity changes nothing and needs no administrator password."
          )
        ).font(.callout).foregroundStyle(MacinityTheme.secondary)
        if !model.checks.isEmpty { banner }
        ForEach(model.checks) { check in row(check) }
        if model.isReading { ProgressView().controlSize(.small) }
        HStack {
          Button(L10n.text("Check again")) { model.refresh() }.disabled(model.isReading)
          if let readAt = model.readAt {
            Text(readAt, style: .time).font(.caption).foregroundStyle(MacinityTheme.secondary)
          }
        }
        privacyCard
      }.padding(28).frame(maxWidth: 1000, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    .onAppear { if model.checks.isEmpty { model.refresh() } }
  }

  private var banner: some View {
    let state = SecurityStatus.overall(model.checks)
    let (text, symbol, tint): (String, String, Color) =
      switch state {
      case .ok: ("Protections look healthy", "checkmark.shield", MacinityTheme.positive)
      case .unknown: ("Some protections could not be read", "questionmark.circle", MacinityTheme.caution)
      case .warning: ("Something deserves attention", "exclamationmark.triangle", MacinityTheme.caution)
      case .bad: ("A key protection is off", "exclamationmark.octagon", MacinityTheme.critical)
      }
    return Label(L10n.text(text), systemImage: symbol).font(.title3.bold()).foregroundStyle(tint)
      .macinitySurface()
  }

  private func row(_ check: SecurityCheck) -> some View {
    let symbol =
      switch check.state {
      case .ok: "checkmark.circle.fill"
      case .unknown: "questionmark.circle"
      case .warning: "exclamationmark.triangle.fill"
      case .bad: "xmark.octagon.fill"
      }
    let tint: Color =
      switch check.state {
      case .ok: MacinityTheme.positive
      case .unknown: MacinityTheme.secondary
      case .warning: MacinityTheme.caution
      case .bad: MacinityTheme.critical
      }
    return HStack(alignment: .top, spacing: 12) {
      Image(systemName: symbol).foregroundStyle(tint).font(.title3)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 4) {
        Text(L10n.text(check.title)).font(.headline)
        Text(L10n.text(check.detail)).font(.callout)
        if !check.advice.isEmpty {
          Text(L10n.text(check.advice)).font(.caption).foregroundStyle(MacinityTheme.secondary)
        }
        if let url = check.settingsURL.flatMap(URL.init(string:)), check.state != .ok {
          Button(L10n.text("Open System Settings")) { NSWorkspace.shared.open(url) }
        }
      }
      Spacer()
    }
    .accessibilityElement(children: .combine)
    .frame(maxWidth: .infinity, alignment: .leading).macinitySurface()
  }

  private var privacyCard: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text(L10n.text("App permissions")).font(.headline)
      Text(
        L10n.text(
          "Which apps may use the camera, microphone, screen or all files is stored in a protected macOS database that Macinity cannot read without Full Disk Access, so it is not listed here. Open the list in System Settings to review each app."
        )
      ).font(.caption).foregroundStyle(MacinityTheme.secondary)
        .fixedSize(horizontal: false, vertical: true)
      LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), alignment: .leading)], alignment: .leading) {
        ForEach(privacyPanes, id: \.title) { pane in
          Button(L10n.text(pane.title)) {
            if let url = URL(string: pane.url) { NSWorkspace.shared.open(url) }
          }
        }
      }
    }.macinitySurface()
  }
}

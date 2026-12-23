import MacinityCore
import MacinityMonitoring
import MacinityStorage
import SwiftUI

@MainActor
final class MacinitySettingsViewModel: ObservableObject {
  @Published private(set) var coverage = DiskAccessProbe().assess()
  @Published private(set) var hasLegacySchedule = ScheduledScanService().hasLegacyLaunchAgent
  @Published private(set) var latestRelease: ReleaseInfo?
  @Published private(set) var isCheckingUpdates = false
  @Published private(set) var isReplacingSchedule = false
  @Published private(set) var installStage: UpdateInstallStage?
  @Published var statusMessage: String?
  @Published var errorMessage: String?
  @Published var replacementIntervalHours = 24

  private let scheduledScan: ScheduledScanService
  private let updateChecker: ReleaseUpdateChecker
  private let installer: UpdateInstaller

  var latestVersion: SemanticVersion? { latestRelease?.version }

  /// An installable newer release exists and no other task is running.
  var updateAvailable: ReleaseInfo? {
    guard let latestRelease, latestRelease.isInstallable,
      let current = SemanticVersion(AppMetadata.version), current < latestRelease.version
    else { return nil }
    return latestRelease
  }

  init(
    scheduledScan: ScheduledScanService = ScheduledScanService(),
    updateChecker: ReleaseUpdateChecker = ReleaseUpdateChecker(),
    installer: UpdateInstaller = UpdateInstaller()
  ) {
    self.scheduledScan = scheduledScan
    self.updateChecker = updateChecker
    self.installer = installer
  }

  func refresh() {
    coverage = DiskAccessProbe().assess()
    hasLegacySchedule = scheduledScan.hasLegacyLaunchAgent
  }

  func replaceLegacySchedule() {
    guard !isReplacingSchedule else { return }
    isReplacingSchedule = true
    errorMessage = nil
    let hours = replacementIntervalHours
    Task {
      do {
        try await scheduledScan.replaceLegacyLaunchAgent(intervalHours: hours)
        statusMessage = L10n.text("Legacy schedule replaced after Macinity bootstrap succeeded.")
      } catch {
        errorMessage = error.localizedDescription
      }
      hasLegacySchedule = scheduledScan.hasLegacyLaunchAgent
      isReplacingSchedule = false
    }
  }

  func checkForUpdates() {
    guard !isCheckingUpdates else { return }
    guard !ScanActivityRegistry.shared.isActive else {
      errorMessage = L10n.text("Finish the active scan before checking for updates.")
      return
    }
    isCheckingUpdates = true
    errorMessage = nil
    Task {
      do {
        latestRelease = try await updateChecker.latestRelease()
        let current = SemanticVersion(AppMetadata.version)
        statusMessage =
          if let latestVersion, let current, current < latestVersion {
            String(
              format: L10n.text("Macinity %@ is available."), latestVersion.description)
          } else {
            L10n.text("You are using the latest public release.")
          }
      } catch {
        errorMessage = error.localizedDescription
      }
      isCheckingUpdates = false
    }
  }

  func installUpdate() {
    guard installStage == nil, let release = updateAvailable else { return }
    guard !ScanActivityRegistry.shared.isActive else {
      errorMessage = L10n.text("Finish the active scan before installing an update.")
      return
    }
    installStage = .downloading
    errorMessage = nil
    statusMessage = nil
    Task {
      do {
        // On success this call quits the app from a detached swapper and never returns here.
        try await installer.installAndRelaunch(release) { [weak self] stage in
          self?.installStage = stage
        }
      } catch {
        errorMessage = error.localizedDescription
        installStage = nil
      }
    }
  }
}

struct SettingsView: View {
  @AppStorage(AppLanguage.storageKey) private var languageCode = AppLanguage.defaultLanguage
    .rawValue
  @AppStorage(AppAppearance.storageKey) private var appearanceCode = AppAppearance.system.rawValue
  @StateObject private var model = MacinitySettingsViewModel()
  @ObservedObject private var monitoring = MacinityRuntime.shared.monitoring
  @State private var confirmsScheduleReplacement = false
  @State private var showsError = false

  var body: some View {
    Form {
      Section(L10n.text("Appearance")) {
        Picker(L10n.text("Appearance"), selection: $appearanceCode) {
          ForEach(AppAppearance.allCases) { Text($0.title).tag($0.rawValue) }
        }.pickerStyle(.radioGroup)
      }
      Section(L10n.text("Language")) {
        MacinityChoicePicker(
          L10n.text("Language"), selection: $languageCode,
          options: AppLanguage.allCases.map { ($0.rawValue, $0.displayName) }, minimumWidth: 120)
      }
      Section(L10n.text("Monitoring")) {
        Toggle(L10n.text("Menu bar quick diagnostics"), isOn: $monitoring.menuBarEnabled)
        Picker(L10n.text("Menu bar indicator"), selection: $monitoring.menuBarIndicator) {
          Text(L10n.text("CPU")).tag(MenuBarIndicator.cpu)
          Text(L10n.text("Memory")).tag(MenuBarIndicator.memory)
          Text(L10n.text("Network")).tag(MenuBarIndicator.network)
        }.pickerStyle(.radioGroup).disabled(!monitoring.menuBarEnabled)
        Text(
          L10n.text(
            "Disabled by default. When enabled, menu bar and windows share one sampler. Background sampling runs every 5 seconds; Quit stops it."
          )
        )
        .font(.caption).foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
      }
      Section(L10n.text("Privacy and coverage")) {
        switch model.coverage {
        case .full:
          Label(L10n.text("Sentinel folders are readable."), systemImage: "checkmark.circle.fill")
            .foregroundStyle(MacinityTheme.positive)
        case .reduced(let paths):
          Label(
            L10n.text("Coverage is reduced until protected folders are readable."),
            systemImage: "exclamationmark.triangle.fill"
          )
          .foregroundStyle(MacinityTheme.caution)
          Text(paths.joined(separator: "\n"))
            .font(.caption.monospaced())
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
        }
        Button(L10n.text("Check again")) { model.refresh() }
      }

      Section(L10n.text("Legacy scheduled scan")) {
        if model.hasLegacySchedule {
          Label(
            L10n.text("A Diskora scheduled scan is installed."),
            systemImage: "calendar.badge.exclamationmark")
          Picker(L10n.text("Run every"), selection: $model.replacementIntervalHours) {
            Text(L10n.text("6 hours")).tag(6)
            Text(L10n.text("12 hours")).tag(12)
            Text(L10n.text("24 hours")).tag(24)
            Text(L10n.text("7 days")).tag(168)
          }
          .pickerStyle(.segmented)
          Button(L10n.text("Replace with Macinity schedule…")) {
            confirmsScheduleReplacement = true
          }
          .disabled(model.isReplacingSchedule)
        } else {
          Label(L10n.text("No Diskora schedule needs migration."), systemImage: "checkmark.circle")
            .foregroundStyle(.secondary)
        }
        Text(
          L10n.text(
            "The old agent remains untouched unless the new scan-only agent bootstraps successfully."
          )
        )
        .font(.caption)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
      }

      Section(L10n.text("Updates")) {
        Text(
          L10n.text(
            "Only when you click the button, Macinity requests public release metadata from GitHub. No scan or device data is sent."
          )
        )
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
        Button {
          model.checkForUpdates()
        } label: {
          if model.isCheckingUpdates {
            ProgressView().controlSize(.small)
          } else {
            Label(L10n.text("Check for Updates"), systemImage: "arrow.triangle.2.circlepath")
          }
        }
        .disabled(model.isCheckingUpdates || model.isReplacingSchedule || model.installStage != nil)

        if let release = model.updateAvailable {
          if let stage = model.installStage {
            HStack(spacing: 8) {
              ProgressView().controlSize(.small)
              Text(stage.message).foregroundStyle(.secondary)
            }
          } else {
            Button {
              model.installUpdate()
            } label: {
              Label(
                String(
                  format: L10n.text("Download and install %@"), release.version.description),
                systemImage: "square.and.arrow.down")
            }
            .disabled(model.isReplacingSchedule)
            Text(
              L10n.text(
                "Macinity downloads the universal DMG, checks it against the release checksum, then replaces this copy and restarts. The old version moves to the Trash."
              )
            )
            .font(.caption).foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
          }
        }
      }

      if let status = model.statusMessage {
        Section {
          Label(status, systemImage: "checkmark.circle")
            .foregroundStyle(.secondary)
        }
      }
    }
    .formStyle(.grouped)
    .scrollContentBackground(.hidden)
    .background(MacinityTheme.canvas)
    .environment(
      \.locale,
      AppLanguage(rawValue: languageCode)?.locale ?? AppLanguage.defaultLanguage.locale
    )
    .tint(MacinityTheme.accent)
    .frame(width: 660, height: 620)
    .onAppear { model.refresh() }
    .onChange(of: model.errorMessage) { showsError = $0 != nil }
    .confirmationDialog(
      L10n.text("Replace the Diskora scheduled scan?"),
      isPresented: $confirmsScheduleReplacement
    ) {
      Button(L10n.text("Replace after verification")) { model.replaceLegacySchedule() }
      Button(L10n.text("Cancel"), role: .cancel) {}
    } message: {
      Text(
        L10n.text(
          "Macinity first installs and bootstraps its scan-only agent. The Diskora plist is removed only after that succeeds."
        ))
    }
    .alert(L10n.text("Settings error"), isPresented: $showsError) {
      Button(L10n.text("Close"), role: .cancel) { model.errorMessage = nil }
    } message: {
      Text(model.errorMessage ?? "")
    }
  }
}

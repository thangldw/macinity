import AppKit
import MacinityChanges
import MacinityCore
import MacinityStorage
import SwiftUI

enum MacinitySection: String, CaseIterable, Identifiable {
  case home
  case checkup
  case diagnostics
  case security
  case processes
  case cpuMemory
  case networkActivity = "diskNetwork"
  case diskActivity
  case networkTools
  case batteryThermal
  case hardware
  case sensors
  case storage
  case projects
  case applications
  case developerTools
  case startup
  case workspaces
  case clipboard
  case fileUtilities
  case devices
  case externalDrives
  case changes
  case healthHistory
  case recovery

  var id: String { rawValue }

  var title: String {
    switch self {
    case .home: L10n.text("Home")
    case .checkup: L10n.text("Health Check")
    case .diagnostics: L10n.text("Smart Diagnostics")
    case .security: L10n.text("Security")
    case .processes: L10n.text("Processes")
    case .cpuMemory: L10n.text("CPU & Memory")
    case .networkTools: L10n.text("Wi-Fi & LAN")
    case .networkActivity: L10n.text("Network Activity")
    case .diskActivity: L10n.text("Disk Activity")
    case .hardware: L10n.text("Hardware Inspector")
    case .sensors: L10n.text("Temperatures & Fans")
    case .batteryThermal: L10n.text("Battery & Thermal")
    case .storage: L10n.text("Storage")
    case .projects: L10n.text("Projects")
    case .externalDrives: L10n.text("External Drives")
    case .devices: L10n.text("Device Inspector")
    case .fileUtilities: L10n.text("File Utilities")
    case .workspaces: L10n.text("Work Profiles")
    case .clipboard: L10n.text("Clipboard & Snippets")
    case .startup: L10n.text("Startup & Background")
    case .developerTools: L10n.text("Developer Tools")
    case .applications: L10n.text("Applications")
    case .healthHistory: L10n.text("Health History")
    case .changes: L10n.text("Change Timeline")
    case .recovery: L10n.text("Recovery")
    }
  }

  var symbol: String {
    switch self {
    case .home: "house"
    case .checkup: "heart.text.square"
    case .diagnostics: "stethoscope"
    case .security: "lock.shield"
    case .processes: "list.bullet.rectangle"
    case .cpuMemory: "cpu"
    case .networkTools: "wifi"
    case .networkActivity: "network"
    case .diskActivity: "externaldrive"
    case .hardware: "desktopcomputer"
    case .sensors: "thermometer.medium"
    case .batteryThermal: "battery.100"
    case .storage: "internaldrive"
    case .projects: "hammer"
    case .externalDrives: "externaldrive.badge.checkmark"
    case .devices: "cable.connector"
    case .fileUtilities: "doc.badge.gearshape"
    case .workspaces: "rectangle.3.group"
    case .clipboard: "doc.on.clipboard"
    case .startup: "power"
    case .developerTools: "wrench.and.screwdriver"
    case .applications: "app.dashed"
    case .healthHistory: "chart.xyaxis.line"
    case .changes: "arrow.trianglehead.2.clockwise.rotate.90"
    case .recovery: "clock.arrow.circlepath"
    }
  }
}

struct MacinityShellView: View {
  @AppStorage(AppLanguage.storageKey) private var languageCode = AppLanguage.defaultLanguage
    .rawValue
  @AppStorage("toolbox.onboarding.completed.v2") private var onboardingCompleted = false
  @ObservedObject private var coordinator: MacinityCoordinator
  @State private var showsOnboarding = false
  @State private var showsHelp = false
  @State private var showsSearch = false

  init(coordinator: MacinityCoordinator = MacinityRuntime.shared.navigation) {
    self.coordinator = coordinator
  }

  var body: some View {
    NavigationSplitView {
      VStack(spacing: 0) {
        HStack(spacing: 10) {
          Image(nsImage: AppBrand.logo)
            .resizable().scaledToFit().frame(width: 32, height: 32)
            .accessibilityHidden(true)
          Text(AppMetadata.displayName).font(.system(size: 23, weight: .bold))
          Spacer(minLength: 0)
        }
        .padding(.horizontal, 28).padding(.vertical, 16)
        Button {
          showsSearch = true
        } label: {
          HStack {
            Image(systemName: "magnifyingglass").accessibilityHidden(true)
            Text(L10n.text("Search Macinity"))
            Spacer()
            Text("⌘K").foregroundStyle(MacinityTheme.secondary)
          }
          .font(.system(size: 13)).padding(.horizontal, 10).padding(.vertical, 8)
          .contentShape(Rectangle())
          .macinityGlassControl(in: RoundedRectangle(cornerRadius: MacinityTheme.compactRadius))
        }
        .buttonStyle(.plain).keyboardShortcut("k", modifiers: .command)
        .padding(.horizontal, 20).padding(.bottom, 10)
        Divider().padding(.horizontal, 16)
        ScrollView {
          VStack(spacing: 4) {
            ForEach(MacinityArea.allCases) { area in areaButton(area) }
          }.padding(.horizontal, 14).padding(.vertical, 12)
        }
        VStack(alignment: .leading, spacing: 12) {
          Divider()
          if #available(macOS 14.0, *) {
            SettingsLink { sidebarLabel(L10n.text("Settings"), symbol: "gearshape") }
          } else {
            Button {
              NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
            } label: {
              sidebarLabel(L10n.text("Settings"), symbol: "gearshape")
            }
          }
          Button {
            showsHelp = true
          } label: {
            sidebarLabel(L10n.text("About Macinity"), symbol: "questionmark.circle")
          }
        }.buttonStyle(.plain).font(.system(size: 13))
          .padding(.horizontal, 28).padding(.vertical, 16)
      }
      .foregroundStyle(MacinityTheme.ink)
      .macinitySidebarBackground()
      .navigationSplitViewColumnWidth(min: 220, ideal: 240, max: 280)
    } detail: {
      detailView.frame(maxWidth: .infinity, maxHeight: .infinity)
        .macinityTopBar { areaTabs }
        // Bound the column's minimum-width proposal before wrapped copy is measured.
        // Otherwise NavigationSplitView can derive a multi-screen minimum height.
        .frame(minWidth: 600)
        .background(MacinityTheme.canvas)
        .navigationTitle(coordinator.selectedSection.title)
    }
    .environment(
      \.locale,
      AppLanguage(rawValue: languageCode)?.locale ?? AppLanguage.defaultLanguage.locale
    )
    // Secondary buttons draw their text in the tint, so it must stay readable on dark surfaces.
    .tint(MacinityTheme.accent)
    .fontDesign(.rounded)
    .background(MainWindowMarker())
    .macinityToolbarBackground()
    .frame(minWidth: 960, minHeight: 640)
    .task {
      if !onboardingCompleted { showsOnboarding = true }
      coordinator.refreshSummaries()
    }
    .sheet(isPresented: $showsHelp) {
      VStack(alignment: .leading, spacing: 18) {
        HStack(spacing: 12) {
          Image(nsImage: AppBrand.logo).resizable().scaledToFit().frame(width: 64, height: 64)
            .accessibilityHidden(true)
          Text(AppMetadata.displayName).font(.system(size: 32, weight: .semibold))
        }
        Text(L10n.text(AppMetadata.tagline)).font(.title2)
        Text(developerCredit)
          .font(.callout)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
        Text(L10n.text("Read-only. Recent trends stay on this Mac and are not saved."))
        Text(L10n.text("Runs locally. No telemetry. Nothing is deleted automatically."))
          .foregroundStyle(.secondary)
        Button(L10n.text("Close")) { showsHelp = false }.keyboardShortcut(.cancelAction)
      }.padding(28).frame(width: 430).background(MacinityTheme.surface)
    }
    .sheet(isPresented: $showsSearch) {
      MacinityToolSearch { section in
        coordinator.open(.section(section))
        showsSearch = false
      }
    }
    .sheet(isPresented: $showsOnboarding) {
      OnboardingView {
        onboardingCompleted = true
        showsOnboarding = false
      }
      .interactiveDismissDisabled()
    }
  }

  private func areaButton(_ area: MacinityArea) -> some View {
    let selected = coordinator.selectedSection.area == area
    return Button {
      coordinator.openArea(area)
    } label: {
      HStack(spacing: 12) {
        Image(systemName: area.symbol)
          .font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
          .frame(width: 30, height: 30)
          .background(area.tint, in: RoundedRectangle(cornerRadius: 10))
          .accessibilityHidden(true)
        Text(area.title).font(.system(size: 14, weight: selected ? .bold : .medium))
          .fixedSize(horizontal: false, vertical: true)
        Spacer(minLength: 0)
      }
      .padding(.horizontal, 10).padding(.vertical, 8)
      .background(
        selected ? MacinityTheme.accentSoft : Color.clear,
        in: RoundedRectangle(cornerRadius: MacinityTheme.compactRadius)
      )
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(selected ? [.isSelected] : [])
  }

  /// The pages of the current area, so the sidebar can stay short.
  @ViewBuilder
  private var areaTabs: some View {
    let sections = coordinator.selectedSection.area.sections
    if sections.count > 1 {
      ScrollView(.horizontal, showsIndicators: false) {
        MacinityGlassGroup(spacing: 4) {
          HStack(spacing: 8) {
            ForEach(sections) { section in
              let selected = coordinator.selectedSection == section
              Button {
                coordinator.open(.section(section))
              } label: {
                Label(section.title, systemImage: section.symbol)
                    .fixedSize()
                  .font(.system(size: 13, weight: selected ? .semibold : .regular))
                  .padding(.horizontal, 14).padding(.vertical, 7)
                  .foregroundStyle(selected ? Color.white : MacinityTheme.ink)
                  .contentShape(Capsule())
                  .macinityGlassControl(fill: selected ? MacinityTheme.action : nil, in: Capsule())
              }
              .buttonStyle(.plain)
              .accessibilityAddTraits(selected ? [.isSelected] : [])
            }
          }.padding(.horizontal, 28).padding(.vertical, 12)
        }
      }
      if #unavailable(macOS 26.0) { Divider() }
    }
  }

  private var developerCredit: AttributedString {
    var credit = AttributedString(L10n.text("Developed by thangldw and Codex"))
    if let range = credit.range(of: "thangldw") {
      credit[range].link = URL(string: "https://thangldw.github.io/")
    }
    return credit
  }

  @ViewBuilder
  private var detailView: some View {
    switch coordinator.selectedSection {
    case .home:
      HomeView(coordinator: coordinator)
    case .checkup:
      HealthCheckView(model: MacinityRuntime.shared.monitoring) {
        coordinator.open(.section($0))
      }
    case .diagnostics:
      SmartDiagnosticsView()
    case .security:
      SecurityStatusView()
    case .processes:
      ProcessesView(model: MacinityRuntime.shared.monitoring, focus: coordinator.processFocus)
    case .cpuMemory:
      CPUMemoryView(model: MacinityRuntime.shared.monitoring)
    case .networkTools:
      NetworkToolsView(monitoring: MacinityRuntime.shared.monitoring)
    case .networkActivity:
      NetworkActivityView(model: MacinityRuntime.shared.monitoring)
    case .diskActivity:
      DiskActivityView(model: MacinityRuntime.shared.monitoring)
    case .batteryThermal:
      BatteryThermalView(model: MacinityRuntime.shared.monitoring)
    case .hardware:
      HardwareInspectorView(model: MacinityRuntime.shared.monitoring, mode: .profile)
    case .sensors:
      HardwareInspectorView(model: MacinityRuntime.shared.monitoring, mode: .sensors)
    case .storage:
      StorageModuleView(destination: .storage, focusPath: coordinator.storageFocusPath)
        .macinitySurface(padding: 0).padding(20)
    case .projects:
      StorageModuleView(destination: .projects).macinitySurface(padding: 0).padding(20)
    case .externalDrives:
      ExternalDrivesView()
    case .devices:
      DeviceInspectorView()
    case .fileUtilities:
      FileUtilitiesView()
    case .workspaces:
      WorkspacePresetsView()
    case .clipboard:
      ClipboardSnippetsView()
    case .startup:
      StartupManagerView()
    case .developerTools:
      DeveloperToolsView()
    case .applications:
      StorageModuleView(
        destination: .applications,
        applicationActivity: { url in
          AnyView(
            AppActivityTimelineView(applicationURL: url, model: MacinityRuntime.shared.monitoring))
        }
      ).macinitySurface(padding: 0).padding(20)
    case .healthHistory:
      HealthHistoryView(
        model: MacinityRuntime.shared.monitoring.health,
        alerts: MacinityRuntime.shared.monitoring.alerts)
    case .changes:
      ChangeTimelineModuleView { path in
        coordinator.open(.reviewStorage(path: path))
      }.macinitySurface(padding: 0).padding(20)
    case .recovery:
      StorageModuleView(destination: .recovery).macinitySurface(padding: 0).padding(20)
    }
  }

  private func sidebarLabel(_ title: String, symbol: String) -> some View {
    HStack(spacing: 10) {
      Image(systemName: symbol)
        .font(.system(size: 15, weight: .medium))
        .frame(width: 22, height: 22)
        .accessibilityHidden(true)
      Text(title)
        .fixedSize(horizontal: false, vertical: true)
      Spacer(minLength: 0)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .contentShape(Rectangle())
  }

}

import AppKit
import MacinityCore
import MacinityStorage
import SwiftUI

@main
struct MacinityApp: App {
  @NSApplicationDelegateAdaptor(MacinityAppDelegate.self) private var appDelegate

  @AppStorage(AppAppearance.storageKey) private var appearanceCode = AppAppearance.system.rawValue
  private var preferredScheme: ColorScheme? {
    (AppAppearance(rawValue: appearanceCode) ?? .system).scheme
  }

  @StateObject private var monitoring = MacinityRuntime.shared.monitoring
  private var menuBarInsertion: Binding<Bool> {
    Binding(
      get: {
        monitoring.menuBarEnabled && !ProcessInfo.processInfo.arguments.contains("--scheduled-scan")
      },
      set: { if monitoring.menuBarEnabled != $0 { monitoring.menuBarEnabled = $0 } })
  }

  init() {
    // macOS remembers a session that ended with no window (closed, then quit) and then opens
    // none at the next launch, which left people in the plainer fallback window every time.
    UserDefaults.standard.register(defaults: ["ApplePersistenceIgnoreState": true])
  }

  var body: some Scene {
    WindowGroup(AppMetadata.displayName) {
      MacinityShellView()
        .preferredColorScheme(preferredScheme)
        .environment(
          \.monitoringDisplayState,
          MonitoringDisplayState(
            paused: monitoring.samplingMode == .paused,
            minimumMaximumAge: monitoring.samplingMode == .menuBar ? 15 : 0))
    }
    .windowStyle(.titleBar)
    .defaultSize(width: 1_320, height: 900)
    .commands {
      CommandGroup(replacing: .appInfo) {
        Button(L10n.text("About Macinity")) { showAboutPanel() }
      }
      CommandGroup(replacing: .newItem) {}
    }

    Settings { SettingsView().preferredColorScheme(preferredScheme) }

    MenuBarExtra(isInserted: menuBarInsertion) {
      MenuBarDiagnosticsView(model: monitoring).preferredColorScheme(preferredScheme)
    } label: {
      HStack(spacing: 4) {
        Image(nsImage: AppBrand.menuIcon).accessibilityLabel(AppMetadata.displayName)
        if let pressure = monitoring.diskPressure, pressure != .healthy {
          Image(systemName: pressure == .critical ? "exclamationmark.octagon.fill" : "externaldrive.badge.exclamationmark")
            .accessibilityLabel(L10n.text(pressure.title))
        }
        Text(monitoring.menuBarTitle).monospacedDigit()
      }
    }
    .menuBarExtraStyle(.window)
  }

  private func showAboutPanel() {
    NSApp.orderFrontStandardAboutPanel(options: [
      .applicationName: AppMetadata.displayName,
      .applicationVersion: AppMetadata.version,
      .version: "Build \(AppMetadata.build)",
      .credits: NSAttributedString(string: L10n.text(AppMetadata.tagline)),
    ])
    NSApp.activate(ignoringOtherApps: true)
  }
}

@MainActor
final class MacinityAppDelegate: NSObject, NSApplicationDelegate {
  private var fallbackWindowController: NSWindowController?
  private let isScheduledScan = ProcessInfo.processInfo.arguments.contains("--scheduled-scan")

  func applicationDidFinishLaunching(_ notification: Notification) {
    if isScheduledScan {
      NSApp.setActivationPolicy(.accessory)
      for window in NSApp.windows { window.orderOut(nil) }
      Task {
        await ScheduledScanService().runNow()
        NSApp.terminate(nil)
      }
      return
    }
    NSApp.setActivationPolicy(.regular)
    MacinityRuntime.shared.monitoring.start()
    let center = NSWorkspace.shared.notificationCenter
    center.addObserver(
      self, selector: #selector(willSleep), name: NSWorkspace.willSleepNotification, object: nil)
    center.addObserver(
      self, selector: #selector(didWake), name: NSWorkspace.didWakeNotification, object: nil)
    for name in [
      NSWindow.willCloseNotification, NSWindow.didMiniaturizeNotification,
      NSWindow.didDeminiaturizeNotification, NSWindow.didBecomeKeyNotification,
      NSWindow.didResignKeyNotification,
    ] {
      NotificationCenter.default.addObserver(
        self, selector: #selector(windowActivityChanged), name: name, object: nil)
    }
    MacinityRuntime.shared.monitoring.setActive(NSApp.isActive)
    // Only the first launch waits for the SwiftUI window; reopen/URL paths act immediately.
    ensureMainWindow(attempt: 0)
  }

  @objc private func windowActivityChanged(_ notification: Notification) {
    DispatchQueue.main.async { self.refreshWindowVisibility() }
  }

  private func refreshWindowVisibility() {
    MacinityRuntime.shared.monitoring.setMainWindowVisible(
      NSApp.windows.contains {
        isMacinityMainWindow($0) && monitoringWindowInUse($0)
      })
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    guard !isScheduledScan else { return false }
    ensureMainWindow()
    return true
  }

  func application(_ application: NSApplication, open urls: [URL]) {
    guard !isScheduledScan else { return }
    for url in urls {
      guard let action = MacinityURLAction.parse(url) else { continue }
      action.perform()
      if case .open = action { ensureMainWindow() }
    }
  }

  func applicationDidBecomeActive(_ notification: Notification) {
    guard !isScheduledScan else { return }
    MacinityRuntime.shared.monitoring.setActive(true)
  }

  func applicationDidResignActive(_ notification: Notification) {
    guard !isScheduledScan else { return }
    MacinityRuntime.shared.monitoring.setActive(false)
  }

  @objc private func willSleep() { MacinityRuntime.shared.monitoring.setSleeping(true) }
  @objc private func didWake() { MacinityRuntime.shared.monitoring.setSleeping(false) }

  func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    guard !isScheduledScan else { return .terminateNow }
    Task {
      await MacinityRuntime.shared.monitoring.stop()
      NSWorkspace.shared.notificationCenter.removeObserver(self)
      NotificationCenter.default.removeObserver(self)
      sender.reply(toApplicationShouldTerminate: true)
    }
    return .terminateLater
  }

  private func mainWindows() -> [NSWindow] {
    NSApp.windows.filter(isMacinityMainWindow)
  }

  /// Keeps exactly one main window. Restored or fallback duplicates are closed so a launch
  /// never leaves two identical workspaces on screen.
  private func collapseDuplicateMainWindows() -> NSWindow? {
    let windows = mainWindows()
    guard let keeper = windows.first(where: { $0 !== fallbackWindowController?.window }) ?? windows.first
    else { return nil }
    for extra in windows where extra !== keeper { extra.close() }
    return keeper
  }

  private func ensureMainWindow(attempt: Int = 12) {
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
      guard let self else { return }
      if let window = self.collapseDuplicateMainWindows() {
        window.isRestorable = false
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        return
      }
      // The SwiftUI window can take longer than one tick to mount and be marked on a slow or
      // first launch. Wait for it (up to ~3 s) before building the fallback, otherwise both
      // windows would appear.
      if attempt < 12 {
        self.ensureMainWindow(attempt: attempt + 1)
        return
      }

      if let controller = self.fallbackWindowController {
        controller.showWindow(nil)
        controller.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        return
      }

      let hostingController = NSHostingController(rootView: MacinityFallbackRootView())
      // Same title bar as the SwiftUI window: page title, sidebar button, content behind it.
      if #available(macOS 14.0, *) { hostingController.sceneBridgingOptions = .all }
      let window = NSWindow(contentViewController: hostingController)
      window.title = AppMetadata.displayName
      window.identifier = NSUserInterfaceItemIdentifier("macinity-main")
      window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
      window.setContentSize(NSSize(width: 1_320, height: 900))
      window.contentMinSize = NSSize(width: 960, height: 640)
      window.isRestorable = false
      window.center()

      let controller = NSWindowController(window: window)
      self.fallbackWindowController = controller
      controller.showWindow(nil)
      window.makeKeyAndOrderFront(nil)
      NSApp.activate(ignoringOtherApps: true)
    }
  }
}

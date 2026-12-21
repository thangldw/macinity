import Foundation
import MacinityCore
import MacinityMonitoring

/// Opt-in, local-only Wi-Fi quality log. One small sample a minute while the app samples;
/// SSID/BSSID are stored as hashes. Nothing is recorded unless the user turns it on.
@MainActor
final class WiFiHistoryViewModel: ObservableObject {
  @Published private(set) var summary: WiFiHistorySummary?
  @Published private(set) var notes: [WiFiFinding] = []
  @Published private(set) var status: String?
  @Published var enabled: Bool {
    didSet { defaults.set(enabled, forKey: "toolbox.wifiHistory.enabled") }
  }
  @Published var windowDays: Int {
    didSet {
      defaults.set(windowDays, forKey: "toolbox.wifiHistory.windowDays")
      Task { await refresh() }
    }
  }
  private let defaults: UserDefaults
  private let store: WiFiHistoryStore
  private var lastTick: Double?
  private var sampling = false

  init(
    defaults: UserDefaults = .standard, directory: URL = AppMetadata.applicationSupportDirectory()
  ) {
    self.defaults = defaults
    store = WiFiHistoryStore(url: directory.appendingPathComponent("wifi-history-v1.json"))
    enabled = defaults.bool(forKey: "toolbox.wifiHistory.enabled")
    windowDays = defaults.integer(forKey: "toolbox.wifiHistory.windowDays") == 7 ? 7 : 1
  }

  /// Called from the monitoring loop. Samples at most once a minute, never while paused.
  func consume(_ snapshot: MonitoringSnapshot, active: Bool) async {
    guard enabled, active, !sampling else { return }
    let tick = snapshot.time.monotonic
    if let lastTick, tick >= lastTick, tick - lastTick < 60 { return }
    lastTick = tick
    sampling = true
    defer { sampling = false }
    let now = Date()
    let overview = await Task.detached { try? NetworkOverviewProvider.read() }.value
    guard let overview else { return }
    // Without any Wi-Fi interface there is nothing to log.
    guard overview.adapters.contains(where: { $0.kind == "Wi-Fi" }) else { return }
    let reading = overview.wifi.first { $0.interface == overview.primary } ?? overview.wifi.first
    do {
      try await store.append(WiFiSample.make(from: reading, at: now))
      status = nil
    } catch {
      status = "Wi-Fi history could not be saved. Existing data is preserved."
    }
    await refresh()
  }

  func refresh() async {
    do {
      let samples = try await store.read(now: Date())
      let result = WiFiHistoryAnalysis.summarize(
        samples, now: Date(), window: Double(windowDays) * 86_400)
      summary = result
      notes = WiFiHistoryAnalysis.notes(result)
    } catch {
      status = "Wi-Fi history could not be read. The existing file is preserved."
    }
  }

  func clear() async {
    do {
      try await store.clear()
      status = "Wi-Fi history cleared."
    } catch {
      status = "Wi-Fi history could not be cleared."
    }
    await refresh()
  }
}

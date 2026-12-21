import Foundation
import MacinityCore
import MacinityMonitoring

/// Opt-in, local-only log of when the Mac was slow and which processes were busy at the time.
/// Stores process names only. Nothing is recorded unless the user turns it on.
@MainActor
final class SlownessHistoryViewModel: ObservableObject {
  @Published private(set) var report: SlownessReport?
  @Published private(set) var notes: [WiFiFinding] = []
  @Published private(set) var status: String?
  @Published var enabled: Bool {
    didSet { defaults.set(enabled, forKey: "toolbox.slowness.enabled") }
  }
  private let defaults: UserDefaults
  private let store: SlownessStore
  private var lastTick: Double?
  private var writing = false
  private let ownName = ProcessInfo.processInfo.processName

  init(
    defaults: UserDefaults = .standard, directory: URL = AppMetadata.applicationSupportDirectory()
  ) {
    self.defaults = defaults
    store = SlownessStore(url: directory.appendingPathComponent("slowness-history-v1.json"))
    enabled = defaults.bool(forKey: "toolbox.slowness.enabled")
  }

  /// Called from the monitoring loop; records at most once a minute and never while paused.
  func consume(_ snapshot: MonitoringSnapshot, active: Bool) async {
    guard enabled, active, !writing else { return }
    let tick = snapshot.time.monotonic
    if let lastTick, tick >= lastTick, tick - lastTick < 60 { return }
    lastTick = tick
    let now = ProcessInfo.processInfo.systemUptime
    let hardware = snapshot.hardware.reading
    let cpu = snapshot.cpu.freshness(at: now, maximumAge: 6) == .available ? snapshot.cpu.value : nil
    let pressure =
      hardware.pressure.freshness(at: now, maximumAge: 6) == .available
      ? hardware.pressure.value?.rawValue : nil
    let thermal =
      hardware.thermal.freshness(at: now, maximumAge: 6) == .available
      ? hardware.thermal.value?.rawValue : nil
    // Without any fresh reading there is nothing honest to record.
    guard cpu != nil || pressure != nil || thermal != nil else { return }
    var raw: [SlowProcess] = []
    if snapshot.processes.freshness(at: now, maximumAge: 6) == .available,
      let processes = snapshot.processes.value
    {
      for process in processes {
        guard process.cpu.freshness(at: now, maximumAge: 6) == .available,
          let load = process.cpu.value
        else { continue }
        let megabytes = process.memory.value.map { Int($0 / 1_048_576) } ?? 0
        raw.append(SlowProcess(name: process.name, cpu: load, residentMB: megabytes))
      }
    }
    let top = SlownessAnalysis.topProcesses(
      raw, memoryPressure: pressure == "warning" || pressure == "critical", ignoring: [ownName])
    let sample = SlowSample(
      at: snapshot.time.wall, cpu: cpu, pressure: pressure, thermal: thermal, top: top)
    writing = true
    defer { writing = false }
    do {
      try await store.append(sample)
      status = nil
    } catch {
      status = "Slowness history could not be saved. Existing data is preserved."
    }
    await refresh()
  }

  func refresh() async {
    do {
      let samples = try await store.read(now: Date())
      let result = SlownessAnalysis.analyze(samples, now: Date(), ignoring: [ownName])
      report = result
      notes = SlownessAnalysis.notes(result)
    } catch {
      status = "Slowness history could not be read. The existing file is preserved."
    }
  }

  func clear() async {
    do {
      try await store.clear()
      status = "Slowness history cleared."
    } catch {
      status = "Slowness history could not be cleared."
    }
    await refresh()
  }
}

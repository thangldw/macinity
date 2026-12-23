import MacinityMonitoring
import MacinityStorage

/// Worst last, so the overall state is the maximum. `unknown` sits above `good`: something that
/// could not be read is never reported as fine.
enum HealthState: Int, Comparable {
  case good, unknown, attention, problem
  static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// One everyday question about the Mac, answered in one sentence.
struct HealthItem: Identifiable, Equatable {
  let id: String
  let title: String
  let symbol: String
  let state: HealthState
  let answer: String
  /// What to do; empty when nothing is needed.
  var advice = ""
  let action: String
  let section: MacinitySection
}

/// Turns readings into the Health Check page. Pure, so every sentence can be tested.
enum HealthCheckup {
  static func disk(_ pressure: DiskPressure?) -> HealthItem {
    let (state, answer, advice): (HealthState, String, String) =
      switch pressure {
      case .healthy: (.good, "There is plenty of free disk space.", "")
      case .low: (.attention, "Disk space is getting low.", "A quick clean can help.")
      case .critical:
        (.problem, "Your disk is almost full.", "Free some space soon so apps keep working.")
      case nil: (.unknown, "Disk space could not be read yet.", "")
      }
    return HealthItem(
      id: "disk", title: "Disk space", symbol: "internaldrive.fill", state: state, answer: answer,
      advice: advice, action: "Free up space", section: .storage)
  }

  static func protection(_ checks: [SecurityCheck]) -> HealthItem {
    let (state, answer): (HealthState, String) =
      switch checks.isEmpty ? nil : SecurityStatus.overall(checks) {
      case .ok: (.good, "The built-in protections are on.")
      case .warning: (.attention, "One of the protections needs a look.")
      case .bad: (.problem, "An important protection is off.")
      case .unknown: (.unknown, "Some protections could not be read.")
      case nil: (.unknown, "Checking the protections…")
      }
    let worst = checks.max { $0.state < $1.state }
    return HealthItem(
      id: "protection", title: "Protection", symbol: "lock.shield.fill", state: state,
      answer: answer, advice: state >= .attention ? worst?.advice ?? "" : "",
      action: "See protections", section: .security)
  }

  static func battery(_ advice: BatteryAdvice?) -> HealthItem {
    let state: HealthState =
      switch advice?.verdict {
      case .good: .good
      // Ageing is normal wear, so it is not raised as something to fix.
      case .watch: .good
      case .service: .attention
      case .unknown, nil: .unknown
      }
    return HealthItem(
      id: "battery", title: "Battery", symbol: "battery.100", state: state,
      answer: advice?.summary ?? "Checking the battery…", action: "See battery",
      section: .batteryThermal)
  }

  static func heat(_ thermal: ThermalLevel?) -> HealthItem {
    let (state, answer, advice): (HealthState, String, String) =
      switch thermal {
      case .nominal: (.good, "The temperature is normal.", "")
      case .fair: (.good, "The Mac is a little warm. That is normal during heavy work.", "")
      case .serious, .critical:
        (
          thermal == .critical ? .problem : .attention,
          "The Mac is running hot and may slow itself down.",
          "Give it some air and close heavy apps you are not using."
        )
      case .unknown, nil: (.unknown, "The temperature could not be read yet.", "")
      }
    return HealthItem(
      id: "heat", title: "Temperature", symbol: "thermometer.medium", state: state, answer: answer,
      advice: advice, action: "See temperatures", section: .sensors)
  }

  /// A snapshot of this moment, and worded that way: it cannot explain an earlier slowdown.
  static func speed(cpu: Double?, memory: MemoryPressureLevel?) -> HealthItem {
    let (state, answer, advice): (HealthState, String, String)
    if memory == .critical || memory == .warning {
      (state, answer, advice) = (
        .attention, "Memory is tight right now.", "Close apps or browser tabs you are not using."
      )
    } else if let cpu, cpu >= SlownessAnalysis.cpuThreshold {
      (state, answer, advice) = (
        .attention, "The processor is very busy right now.", "See which app is keeping it busy."
      )
    } else if cpu == nil {
      (state, answer, advice) = (.unknown, "Speed could not be measured yet.", "")
    } else {
      (state, answer, advice) = (.good, "Nothing is straining the Mac right now.", "")
    }
    return HealthItem(
      id: "speed", title: "Speed", symbol: "speedometer", state: state, answer: answer,
      advice: advice, action: "Find the cause", section: .diagnostics)
  }

  static func headline(_ items: [HealthItem], checking: Bool) -> (
    state: HealthState, face: String, title: String, detail: String
  ) {
    let worst = items.map(\.state).max() ?? .unknown
    switch worst {
    case .problem:
      return (worst, "😟", "Your Mac needs some attention", "Start with the item marked in red.")
    case .attention:
      return (worst, "🤔", "Something could use a look", "Nothing urgent. The items below say what to do.")
    case .unknown where checking:
      return (worst, "🙂", "Checking your Mac…", "This takes a few seconds.")
    case .unknown:
      return (worst, "🙂", "No problems found", "Some checks could not be completed.")
    case .good:
      return (worst, "😊", "Your Mac is doing fine", "Nothing needs your attention.")
    }
  }
}

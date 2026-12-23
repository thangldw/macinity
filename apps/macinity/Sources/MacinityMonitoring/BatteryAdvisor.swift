import Foundation

public enum BatteryVerdict: String, Sendable, Equatable {
  case good, watch, service, unknown
}

public struct BatteryAdvice: Sendable, Equatable {
  public let verdict: BatteryVerdict
  public let summary: String
  public let findings: [WiFiFinding]
}

/// Turns raw battery numbers into a plain-language verdict. Pure: callers pass what they read.
public enum BatteryAdvisor {
  /// Apple rates current Mac notebook batteries for 1000 full charge cycles.
  public static let ratedCycles = 1_000
  /// Below this share of design capacity Apple treats the battery as consumed.
  public static let serviceCapacity = 80.0
  public static let watchCapacity = 85.0

  /// Share of observed time spent on external power at a high charge. Only recorded ranges
  /// count; gaps (sleep, app closed) are never bridged.
  public static func highChargeShare(_ intervals: [BatteryHistoryInterval]) -> (share: Double, observedHours: Double) {
    var plugged = 0.0
    var observed = 0.0
    for interval in intervals {
      let seconds = max(0, interval.end.timeIntervalSince(interval.start))
      observed += seconds
      if interval.state == "External power (not charging)", interval.startLevel >= 95,
        interval.endLevel >= 95
      {
        plugged += seconds
      }
    }
    guard observed > 0 else { return (0, 0) }
    return (plugged / observed, observed / 3600)
  }

  public static func advise(
    maximumCapacity: Double?, cycles: Int?, condition: String?,
    intervals: [BatteryHistoryInterval] = []
  ) -> BatteryAdvice {
    var findings: [WiFiFinding] = []
    var verdict = BatteryVerdict.unknown

    func raise(_ next: BatteryVerdict) {
      let order: [BatteryVerdict: Int] = [.unknown: 0, .good: 1, .watch: 2, .service: 3]
      if order[next]! > order[verdict]! { verdict = next }
    }

    if let condition, ["Check Battery", "Service Battery", "Replace Now", "Replace Soon", "Service Recommended"].contains(condition) {
      raise(.service)
      findings.append(
        .init(
          id: "condition", severity: .warning, title: "macOS recommends servicing the battery",
          detail: "macOS reports the battery condition as needing service. Consider a replacement through Apple or an authorised repairer."))
    }
    if let capacity = maximumCapacity {
      if capacity < serviceCapacity {
        raise(.service)
        findings.append(
          .init(
            id: "capacity", severity: .warning, title: "Capacity is below 80% of new",
            detail: "Below 80% Apple considers the battery consumed. It still works, but runtime will be noticeably shorter."))
      } else if capacity < watchCapacity {
        raise(.watch)
        findings.append(
          .init(
            id: "capacity", severity: .warning, title: "Capacity is getting close to 80%",
            detail: "The battery has lost a fair amount of capacity. Plan for a replacement in the next year or two if you rely on battery."))
      } else {
        raise(.good)
      }
    }
    if let cycles {
      if cycles >= ratedCycles {
        raise(.watch)
        findings.append(
          .init(
            id: "cycles", severity: .warning, title: "Charge cycles have reached the rated limit",
            detail: "Apple rates Mac notebook batteries for about 1000 cycles. Capacity usually keeps dropping from here."))
      } else if cycles >= ratedCycles * 8 / 10 {
        raise(.watch)
        findings.append(
          .init(
            id: "cycles", severity: .info, title: "Charge cycles are approaching the rated limit",
            detail: "The battery has used most of its rated charge cycles."))
      } else if verdict == .unknown {
        raise(.good)
      }
    }

    let high = highChargeShare(intervals)
    if high.observedHours >= 24, high.share >= 0.6 {
      findings.append(
        .init(
          id: "pluggedHigh", severity: .info, title: "The Mac sits fully charged on power most of the time",
          detail: "Staying at 100% ages a battery faster. Turn on Optimized Battery Charging in System Settings → Battery, or unplug now and then."))
    }

    let summary: String
    switch verdict {
    case .good: summary = "The battery is in good shape."
    case .watch: summary = "The battery is ageing normally. Keep an eye on it."
    case .service: summary = "The battery has worn out and a replacement is worth considering."
    case .unknown: summary = "Not enough battery data to give a verdict."
    }
    return BatteryAdvice(verdict: verdict, summary: summary, findings: findings)
  }
}

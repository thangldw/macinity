import Foundation

/// One process worth remembering at a slow moment. Name only: no path, arguments or user data.
public struct SlowProcess: Codable, Sendable, Equatable {
  public let name: String
  public let cpu: Double
  public let residentMB: Int
  public init(name: String, cpu: Double, residentMB: Int) {
    self.name = name
    self.cpu = cpu
    self.residentMB = residentMB
  }
}

/// A once-a-minute record of how loaded the Mac was and who was busiest.
public struct SlowSample: Codable, Sendable, Equatable {
  public let at: Date
  public let cpu: Double?
  /// "normal", "warning" or "critical"; nil when unobserved.
  public let pressure: String?
  /// "nominal", "fair", "serious" or "critical"; nil when unobserved.
  public let thermal: String?
  public let top: [SlowProcess]

  public init(at: Date, cpu: Double?, pressure: String?, thermal: String?, top: [SlowProcess]) {
    self.at = at
    self.cpu = cpu
    self.pressure = pressure
    self.thermal = thermal
    self.top = top
  }

  public var cpuSlow: Bool { (cpu ?? 0) >= SlownessAnalysis.cpuThreshold }
  public var memorySlow: Bool { pressure == "warning" || pressure == "critical" }
  public var thermalSlow: Bool { thermal == "serious" || thermal == "critical" }
  public var isSlow: Bool { cpuSlow || memorySlow || thermalSlow }
}

public struct SlownessArchive: Codable, Sendable, Equatable {
  public var schemaVersion = 1
  public var samples: [SlowSample] = []
  public init() {}
}

/// Bounded, serialized local storage. A corrupt or unknown file is preserved and blocks writes.
public actor SlownessStore {
  public static let maximumSamples = 10_080
  public static let minimumInterval: TimeInterval = 55
  private let url: URL
  private var archive = SlownessArchive()
  private var loaded = false
  private var blocked = false

  public init(url: URL) { self.url = url }

  public func read(now: Date) throws -> [SlowSample] {
    try load()
    prune(now: now)
    return archive.samples
  }

  @discardableResult
  public func append(_ sample: SlowSample) throws -> [SlowSample] {
    try load()
    guard Self.valid(sample) else { throw CocoaError(.fileWriteInvalidFileName) }
    if let last = archive.samples.last,
      sample.at.timeIntervalSince(last.at) < Self.minimumInterval
    {
      return archive.samples
    }
    archive.samples.append(sample)
    prune(now: sample.at)
    try save()
    return archive.samples
  }

  public func clear() throws {
    try load()
    archive.samples = []
    try save()
  }

  private func load() throws {
    if blocked { throw CocoaError(.fileReadCorruptFile) }
    guard !loaded else { return }
    do {
      if FileManager.default.fileExists(atPath: url.path) {
        let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        guard size <= 16 * 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
        let decoded = try JSONDecoder().decode(SlownessArchive.self, from: Data(contentsOf: url))
        guard decoded.schemaVersion == 1, decoded.samples.count <= Self.maximumSamples,
          decoded.samples.allSatisfy(Self.valid),
          zip(decoded.samples, decoded.samples.dropFirst()).allSatisfy({ $0.at < $1.at })
        else { throw CocoaError(.fileReadCorruptFile) }
        archive = decoded
      }
      loaded = true
    } catch {
      blocked = true
      throw error
    }
  }

  private func prune(now: Date) {
    let cutoff = now.addingTimeInterval(-7 * 86_400)
    archive.samples = Array(archive.samples.filter { $0.at >= cutoff }.suffix(Self.maximumSamples))
  }

  private func save() throws {
    let data = try JSONEncoder().encode(archive)
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try data.write(to: url, options: .atomic)
  }

  private static func valid(_ sample: SlowSample) -> Bool {
    sample.at.timeIntervalSince1970.isFinite
      && (sample.cpu.map { $0.isFinite && $0 >= 0 && $0 <= 100_000 } ?? true)
      && (sample.pressure.map { ["normal", "warning", "critical"].contains($0) } ?? true)
      && (sample.thermal.map { ["nominal", "fair", "serious", "critical"].contains($0) } ?? true)
      && sample.top.count <= 8
      && sample.top.allSatisfy {
        $0.name.count <= 120 && $0.cpu.isFinite && $0.cpu >= 0 && $0.residentMB >= 0
      }
  }
}

public enum SlownessKind: String, Codable, Sendable { case cpu, memory }

public struct SlowCause: Sendable, Equatable, Identifiable {
  public var id: String { kind.rawValue + ":" + name }
  public let name: String
  public let kind: SlownessKind
  /// Slow moments (of that kind) in which this process was among the busiest.
  public let slowSamples: Int
  public let averageCPU: Double
  public let averageResidentMB: Int
  /// Distinct day+hour slots in which it showed up: a high number means it keeps coming back.
  public let distinctHours: Int
  public let recurring: Bool
  /// What a well-known macOS background job is, when we recognise it.
  public let explanation: String?
}

public struct SlownessReport: Sendable, Equatable {
  public let sampleCount: Int
  public let slowSamples: Int
  public let cpuSlow: Int
  public let memorySlow: Int
  public let thermalSlow: Int
  public let causes: [SlowCause]
  public var slowFraction: Double { sampleCount == 0 ? 0 : Double(slowSamples) / Double(sampleCount) }
}

public enum SlownessAnalysis {
  public static let cpuThreshold = 85.0
  public static let minimumSamples = 20
  /// A process must be at least this busy to be remembered or blamed.
  public static let processThreshold = 10.0
  public static let recurringHours = 3

  /// macOS background jobs that are normal, temporary and not a fault.
  static let knownJobs: [String: String] = [
    "mds_stores": "Spotlight is indexing files. It is normal after updates or large file changes and usually finishes on its own.",
    "mds": "Spotlight is indexing files. It is normal after updates or large file changes.",
    "mdworker_shared": "Spotlight is reading files to index them. Normal and temporary.",
    "photoanalysisd": "Photos is analysing your library (faces, scenes). It runs while the Mac is idle and plugged in.",
    "mediaanalysisd": "Photos/Visual Look Up is analysing images. It slows down when the library changes a lot.",
    "backupd": "Time Machine is backing up.",
    "bird": "iCloud Drive is syncing files.",
    "cloudd": "iCloud is syncing data.",
    "fileproviderd": "A cloud storage provider (iCloud, Google Drive, OneDrive…) is syncing files.",
    "softwareupdated": "macOS is checking for or preparing an update.",
    "kernel_task": "kernel_task rises when macOS is deliberately slowing the Mac to cool it down. High values point to heat, not a faulty app.",
    "XProtect": "macOS is scanning for malware.",
    "syspolicyd": "macOS is verifying apps before opening them.",
  ]

  public static func analyze(
    _ samples: [SlowSample], now: Date, window: TimeInterval = 7 * 86_400,
    ignoring ignored: Set<String> = [], calendar: Calendar = .current
  ) -> SlownessReport {
    let items = samples.filter { $0.at >= now.addingTimeInterval(-window) && $0.at <= now }
    let slow = items.filter(\.isSlow)

    struct Tally {
      var samples = 0
      var cpu = 0.0
      var memory = 0
      var hours = Set<DateComponents>()
    }
    var tallies: [String: Tally] = [:]
    func key(_ kind: SlownessKind, _ name: String) -> String { kind.rawValue + "\u{1}" + name }
    for sample in slow {
      let slot = calendar.dateComponents([.year, .month, .day, .hour], from: sample.at)
      if sample.cpuSlow {
        for process in sample.top where process.cpu >= processThreshold && !ignored.contains(process.name) {
          var tally = tallies[key(.cpu, process.name)] ?? Tally()
          tally.samples += 1
          tally.cpu += process.cpu
          tally.memory += process.residentMB
          tally.hours.insert(slot)
          tallies[key(.cpu, process.name)] = tally
        }
      }
      if sample.memorySlow {
        for process in sample.top.sorted(by: { $0.residentMB > $1.residentMB }).prefix(2)
        where process.residentMB > 0 && !ignored.contains(process.name) {
          var tally = tallies[key(.memory, process.name)] ?? Tally()
          tally.samples += 1
          tally.cpu += process.cpu
          tally.memory += process.residentMB
          tally.hours.insert(slot)
          tallies[key(.memory, process.name)] = tally
        }
      }
    }
    let causes = tallies.map { entry -> SlowCause in
      let parts = entry.key.split(separator: "\u{1}", maxSplits: 1).map(String.init)
      let kind = SlownessKind(rawValue: parts[0]) ?? .cpu
      let name = parts.count > 1 ? parts[1] : entry.key
      return SlowCause(
        name: name, kind: kind, slowSamples: entry.value.samples,
        averageCPU: entry.value.cpu / Double(entry.value.samples),
        averageResidentMB: entry.value.memory / entry.value.samples,
        distinctHours: entry.value.hours.count, recurring: entry.value.hours.count >= recurringHours,
        explanation: knownJobs[name])
    }.filter { $0.slowSamples >= 2 }
      .sorted {
        $0.slowSamples != $1.slowSamples
          ? $0.slowSamples > $1.slowSamples : $0.name < $1.name
      }

    return SlownessReport(
      sampleCount: items.count, slowSamples: slow.count, cpuSlow: slow.filter(\.cpuSlow).count,
      memorySlow: slow.filter(\.memorySlow).count, thermalSlow: slow.filter(\.thermalSlow).count,
      causes: Array(causes.prefix(8)))
  }

  /// Groups same-named processes (Chrome helpers, XPC services) and keeps the busiest few, so a
  /// browser split into many helpers is seen as one load. `memoryPressure` also keeps the two
  /// largest by memory.
  public static func topProcesses(
    _ raw: [SlowProcess], memoryPressure: Bool, ignoring ignored: Set<String> = []
  ) -> [SlowProcess] {
    var merged: [String: SlowProcess] = [:]
    for process in raw where !ignored.contains(process.name) && process.cpu.isFinite {
      let old = merged[process.name]
      merged[process.name] = SlowProcess(
        name: process.name, cpu: (old?.cpu ?? 0) + max(0, process.cpu),
        residentMB: (old?.residentMB ?? 0) + process.residentMB)
    }
    let all = Array(merged.values)
    let busiest = all.filter { $0.cpu >= processThreshold }.sorted {
      $0.cpu != $1.cpu ? $0.cpu > $1.cpu : $0.name < $1.name
    }.prefix(3)
    var result = Array(busiest)
    if memoryPressure {
      for process in all.sorted(by: {
        $0.residentMB != $1.residentMB ? $0.residentMB > $1.residentMB : $0.name < $1.name
      }).prefix(2) where !result.contains(where: { $0.name == process.name }) {
        result.append(process)
      }
    }
    return result
  }

  /// Plain-language summary. Nothing is claimed from too little data.
  public static func notes(_ report: SlownessReport) -> [WiFiFinding] {
    guard report.sampleCount >= minimumSamples else {
      return [
        WiFiFinding(
          id: "slow.insufficient", severity: .info, title: "Not enough history yet",
          detail: "Keep recording. Findings appear after at least \(minimumSamples) samples.")
      ]
    }
    guard report.slowSamples > 0 else {
      return [
        WiFiFinding(
          id: "slow.none", severity: .info, title: "No slow periods recorded",
          detail: "CPU, memory and temperature stayed in a normal range in this period.")
      ]
    }
    var result: [WiFiFinding] = []
    let minutes = report.slowSamples
    result.append(
      WiFiFinding(
        id: "slow.summary", severity: report.slowFraction >= 0.2 ? .warning : .notice,
        title: "Slow for about \(minutes) min of \(report.sampleCount)",
        detail:
          "CPU was very high \(report.cpuSlow) min, memory pressure was raised \(report.memorySlow) min and the Mac was running hot \(report.thermalSlow) min. A minute can count in more than one."
      ))
    if report.thermalSlow >= max(3, report.slowSamples / 2) {
      result.append(
        WiFiFinding(
          id: "slow.thermal", severity: .notice, title: "Heat is a main cause",
          detail:
            "The Mac spent a lot of the slow time hot, and macOS slows itself down to cool off. Check airflow, a hot environment, or whatever keeps the CPU busy."
        ))
    }
    for cause in report.causes.prefix(3) {
      let busy =
        cause.kind == .cpu
        ? "It was using about \(Int(cause.averageCPU.rounded()))% CPU when the Mac was slow."
        : "It was holding about \(cause.averageResidentMB) MB of memory when the Mac was slow."
      let again = cause.recurring ? " It keeps coming back (\(cause.distinctHours) different hours)." : ""
      result.append(
        WiFiFinding(
          id: "slow.cause." + cause.id, severity: cause.recurring ? .warning : .notice,
          title: "\(cause.name) was busy during \(cause.slowSamples) slow minutes",
          detail:
            busy + again + (cause.explanation.map { " " + $0 } ?? "")))
    }
    return result
  }
}

import Foundation

/// One local Wi-Fi observation. SSID/BSSID are stored only as short hashes: enough to
/// notice a roam or a network change, never enough to read the name back.
public struct WiFiSample: Codable, Sendable, Equatable {
  public let at: Date
  public let connected: Bool
  public let rssi: Int?
  public let noise: Int?
  public let rateMbps: Double?
  public let channel: Int?
  public let networkKey: String?
  public let accessPointKey: String?

  public init(
    at: Date, connected: Bool, rssi: Int? = nil, noise: Int? = nil, rateMbps: Double? = nil,
    channel: Int? = nil, networkKey: String? = nil, accessPointKey: String? = nil
  ) {
    self.at = at
    self.connected = connected
    self.rssi = rssi
    self.noise = noise
    self.rateMbps = rateMbps
    self.channel = channel
    self.networkKey = networkKey
    self.accessPointKey = accessPointKey
  }

  public var snr: Int? {
    guard let rssi, let noise else { return nil }
    return rssi - noise
  }

  /// A reading with a signal or an access point counts as connected. A missing reading
  /// (Wi-Fi off or no interface) is a disconnected sample.
  public static func make(from reading: WiFiReading?, at: Date) -> WiFiSample {
    guard let reading, reading.rssi != nil || reading.bssid != nil else {
      return WiFiSample(at: at, connected: false)
    }
    return WiFiSample(
      at: at, connected: true, rssi: reading.rssi, noise: reading.noise,
      rateMbps: reading.transmitMbps, channel: reading.channel,
      networkKey: reading.ssid.map(Self.shortHash), accessPointKey: reading.bssid.map(Self.shortHash))
  }

  /// FNV-1a 64-bit, 8 hex chars. Not cryptographic; it only needs to be stable and lossy.
  static func shortHash(_ text: String) -> String {
    var hash: UInt64 = 0xcbf2_9ce4_8422_2325
    for byte in text.utf8 {
      hash ^= UInt64(byte)
      hash = hash &* 0x100_0000_01b3
    }
    return String(format: "%08x", UInt32(truncatingIfNeeded: hash ^ (hash >> 32)))
  }
}

public struct WiFiHistoryArchive: Codable, Sendable, Equatable {
  public var schemaVersion = 1
  public var samples: [WiFiSample] = []
  public init() {}
}

/// Bounded, serialized local storage. A corrupt or unknown file is preserved and blocks writes.
public actor WiFiHistoryStore {
  public static let maximumSamples = 10_080
  public static let minimumInterval: TimeInterval = 55
  private let url: URL
  private var archive = WiFiHistoryArchive()
  private var loaded = false
  private var blocked = false

  public init(url: URL) { self.url = url }

  public func read(now: Date, retentionDays: Int = 7) throws -> [WiFiSample] {
    try load()
    prune(now: now, days: retentionDays)
    return archive.samples
  }

  @discardableResult
  public func append(_ sample: WiFiSample, retentionDays: Int = 7) throws -> [WiFiSample] {
    try load()
    guard sample.at.timeIntervalSince1970.isFinite, Self.valid(sample) else {
      throw CocoaError(.fileWriteInvalidFileName)
    }
    if let last = archive.samples.last {
      guard sample.at.timeIntervalSince(last.at) >= Self.minimumInterval else {
        return archive.samples
      }
    }
    archive.samples.append(sample)
    prune(now: sample.at, days: retentionDays)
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
        guard size <= 8 * 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
        let decoded = try JSONDecoder().decode(WiFiHistoryArchive.self, from: Data(contentsOf: url))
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

  private func prune(now: Date, days: Int) {
    let cutoff = now.addingTimeInterval(-Double(min(max(days, 1), 7)) * 86_400)
    archive.samples = Array(archive.samples.filter { $0.at >= cutoff }.suffix(Self.maximumSamples))
  }

  private func save() throws {
    let data = try JSONEncoder().encode(archive)
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try data.write(to: url, options: .atomic)
  }

  private static func valid(_ sample: WiFiSample) -> Bool {
    sample.at.timeIntervalSince1970.isFinite
      && (sample.rssi.map { (-130...0).contains($0) } ?? true)
      && (sample.noise.map { (-130...0).contains($0) } ?? true)
      && (sample.rateMbps.map { $0.isFinite && $0 >= 0 } ?? true)
      && (sample.networkKey?.count ?? 0) <= 16 && (sample.accessPointKey?.count ?? 0) <= 16
      && (sample.connected || sample.rssi == nil)
  }
}

public struct WiFiHistoryBucket: Sendable, Equatable, Identifiable {
  public var id: Date { start }
  public let start: Date
  public let averageRSSI: Double?
  public let samples: Int
  public let disconnected: Int
}

public struct WiFiHistorySummary: Sendable, Equatable {
  public let sampleCount: Int
  public let span: TimeInterval
  public let connectedFraction: Double
  public let medianRSSI: Int?
  public let minimumRSSI: Int?
  public let weakFraction: Double?
  public let medianRateMbps: Double?
  public let drops: Int
  public let roams: Int
  public let worstHour: Int?
  public let hourly: [WiFiHistoryBucket]
}

public enum WiFiHistoryAnalysis {
  /// Samples further apart than this are a recording gap (app closed, Mac asleep), not evidence.
  public static let continuityLimit: TimeInterval = 180
  public static let weakThreshold = -75
  public static let minimumSamples = 10

  public static func summarize(
    _ samples: [WiFiSample], now: Date, window: TimeInterval = 86_400,
    calendar: Calendar = .current
  ) -> WiFiHistorySummary {
    let cutoff = now.addingTimeInterval(-window)
    let items = samples.filter { $0.at >= cutoff && $0.at <= now }.sorted { $0.at < $1.at }
    let connected = items.filter(\.connected)
    let signals = connected.compactMap(\.rssi).sorted()
    let weak = signals.filter { $0 <= weakThreshold }.count
    let rates = connected.compactMap(\.rateMbps).sorted()

    var drops = 0
    var roams = 0
    for (a, b) in zip(items, items.dropFirst()) where b.at.timeIntervalSince(a.at) <= continuityLimit {
      if a.connected && !b.connected {
        drops += 1
      } else if a.connected && b.connected, let x = a.accessPointKey, let y = b.accessPointKey,
        x != y, a.networkKey == b.networkKey
      {
        roams += 1
      }
    }

    var perHour: [Int: (weak: Int, total: Int)] = [:]
    for sample in connected {
      guard let rssi = sample.rssi else { continue }
      let hour = calendar.component(.hour, from: sample.at)
      var entry = perHour[hour] ?? (0, 0)
      entry.total += 1
      if rssi <= weakThreshold { entry.weak += 1 }
      perHour[hour] = entry
    }
    let worst = perHour.filter { $0.value.total >= 5 && $0.value.weak > 0 }
      .max { l, r in
        let a = Double(l.value.weak) / Double(l.value.total)
        let b = Double(r.value.weak) / Double(r.value.total)
        return a == b ? l.key > r.key : a < b
      }?.key

    var grouped: [Date: [WiFiSample]] = [:]
    for sample in items {
      let start = calendar.dateInterval(of: .hour, for: sample.at)?.start ?? sample.at
      grouped[start, default: []].append(sample)
    }
    let hourly = grouped.keys.sorted().map { start -> WiFiHistoryBucket in
      let group = grouped[start] ?? []
      let values = group.compactMap(\.rssi)
      return WiFiHistoryBucket(
        start: start,
        averageRSSI: values.isEmpty ? nil : Double(values.reduce(0, +)) / Double(values.count),
        samples: group.count, disconnected: group.filter { !$0.connected }.count)
    }

    return WiFiHistorySummary(
      sampleCount: items.count,
      span: (items.last?.at).flatMap { last in items.first.map { last.timeIntervalSince($0.at) } }
        ?? 0,
      connectedFraction: items.isEmpty ? 0 : Double(connected.count) / Double(items.count),
      medianRSSI: signals.isEmpty ? nil : signals[signals.count / 2],
      minimumRSSI: signals.first,
      weakFraction: signals.isEmpty ? nil : Double(weak) / Double(signals.count),
      medianRateMbps: rates.isEmpty ? nil : rates[rates.count / 2],
      drops: drops, roams: roams, worstHour: worst, hourly: hourly)
  }

  /// Plain-language observations. Nothing is reported from too little data.
  public static func notes(_ summary: WiFiHistorySummary) -> [WiFiFinding] {
    guard summary.sampleCount >= minimumSamples else {
      return [
        WiFiFinding(id: "history.insufficient", severity: .info, title: "Not enough history yet",
          detail:
            "Keep recording for a while. Notes appear once there are at least \(minimumSamples) samples.")
      ]
    }
    var result: [WiFiFinding] = []
    if summary.drops >= 3 {
      result.append(
        WiFiFinding(id: "history.drops", severity: summary.drops >= 6 ? .warning : .info, title: "Connection dropped \(summary.drops) times",
          detail:
            "Wi-Fi went from connected to disconnected \(summary.drops) times in this period. Repeated drops usually point at the router, its channel, or interference rather than the Mac."
        ))
    }
    if let weak = summary.weakFraction, weak >= 0.25 {
      result.append(
        WiFiFinding(id: "history.weak", severity: weak >= 0.5 ? .warning : .info,
          title: "Weak signal \(Int((weak * 100).rounded()))% of the time",
          detail:
            "Signal was at or below \(weakThreshold) dBm for a large share of samples. Moving closer to the router or adding an access point is the usual fix."
        ))
    }
    if summary.roams >= 6 {
      result.append(
        WiFiFinding(id: "history.roaming", severity: .info, title: "Switched access points \(summary.roams) times",
          detail:
            "Frequent roaming between access points of one network can cause short stalls. If this Mac mostly stays in one place, the signals from two access points may be similar."
        ))
    }
    if let worst = summary.worstHour {
      let hour = worst < 10 ? "0\(worst)" : "\(worst)"
      result.append(
        WiFiFinding(id: "history.worstHour", severity: .info, title: "Weakest around \(hour):00",
          detail:
            "Signal was weak most often in this hour of the day. Neighbouring networks or household devices may be busiest then."
        ))
    }
    if result.isEmpty {
      result.append(
        WiFiFinding(id: "history.clear", severity: .info, title: "No Wi-Fi problems seen",
          detail: "Signal and connection were steady in the recorded period."))
    }
    return result
  }
}

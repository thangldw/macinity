import Foundation

public enum WiFiFindingSeverity: Int, Comparable, Sendable {
  case info
  case notice
  case warning

  public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

public struct WiFiFinding: Identifiable, Sendable, Equatable {
  public let id: String
  public let severity: WiFiFindingSeverity
  public let title: String
  public let detail: String
}

/// Where along the path a failure most likely sits, from one connection check.
public enum NetworkLayer: String, Sendable, Equatable {
  /// The Mac cannot reach its own router: Wi-Fi signal, interference or the router itself.
  case localLink
  /// The router answers but the destination does not: router uplink, ISP or remote service.
  case upstream
  /// Connections work by address but names do not resolve.
  case dns
  case healthy
  /// Not enough checks ran to say.
  case unknown
}

public struct LayerDiagnosis: Sendable, Equatable {
  public let layer: NetworkLayer
  public let summary: String
}

public struct WiFiAdvisorInput: Sendable {
  public var reading: WiFiReading?
  public var nearby: [NearbyWiFi]
  public var checks: [ConnectionCheck]
  public var gatewayLatency: LatencyReport?

  public init(
    reading: WiFiReading?, nearby: [NearbyWiFi] = [], checks: [ConnectionCheck] = [],
    gatewayLatency: LatencyReport? = nil
  ) {
    self.reading = reading
    self.nearby = nearby
    self.checks = checks
    self.gatewayLatency = gatewayLatency
  }
}

/// Turns raw Wi-Fi readings and connection checks into plain-language findings.
///
/// Every rule states the evidence it used. Values that macOS redacted (a nil SSID or RSSI, for
/// example when Location permission is missing) are treated as unknown, never as a problem.
public enum WiFiAdvisor {
  static let weakSignal = -75
  static let fairSignal = -67
  static let goodSNR = 25
  static let poorSNR = 15

  public static func analyze(_ input: WiFiAdvisorInput) -> [WiFiFinding] {
    var findings: [WiFiFinding] = []
    if let reading = input.reading {
      findings += linkFindings(reading)
      findings += bandFindings(reading, nearby: input.nearby)
      findings += congestionFindings(reading, nearby: input.nearby)
    }
    let diagnosis = diagnoseLayer(checks: input.checks, gatewayLatency: input.gatewayLatency)
    if diagnosis.layer != .unknown {
      findings.append(
        WiFiFinding(
          id: "layer:\(diagnosis.layer.rawValue)",
          severity: diagnosis.layer == .healthy ? .info : .warning,
          title: layerTitle(diagnosis.layer), detail: diagnosis.summary))
    }
    return findings.sorted { $0.severity > $1.severity }
  }

  // MARK: Signal quality

  static func linkFindings(_ reading: WiFiReading) -> [WiFiFinding] {
    var findings: [WiFiFinding] = []
    if let rssi = reading.rssi {
      if rssi <= weakSignal {
        findings.append(
          .init(
            id: "signal:weak", severity: .warning, title: "Weak Wi-Fi signal",
            detail:
              "Signal is \(rssi) dBm (at or below \(weakSignal) dBm is weak). Move closer to the router or remove obstacles between you and it."
          ))
      } else if rssi <= fairSignal {
        findings.append(
          .init(
            id: "signal:fair", severity: .notice, title: "Fair Wi-Fi signal",
            detail:
              "Signal is \(rssi) dBm. Usable, but large downloads and video calls may suffer."))
      }
    }
    if let snr = reading.snr {
      if snr < poorSNR {
        findings.append(
          .init(
            id: "snr:poor", severity: .warning, title: "Low signal-to-noise ratio",
            detail:
              "SNR is \(snr) dB (below \(poorSNR) dB). Noise or interference is close to the signal strength, which usually slows the connection."
          ))
      } else if snr < goodSNR {
        findings.append(
          .init(
            id: "snr:low", severity: .notice, title: "Modest signal-to-noise ratio",
            detail:
              "SNR is \(snr) dB (\(goodSNR) dB or more is comfortable). Interference may be limiting speed."
          ))
      }
    }
    if let rate = reading.transmitMbps, reading.rssi.map({ $0 > fairSignal }) ?? true {
      if rate < 24 {
        findings.append(
          .init(
            id: "rate:very-low", severity: .warning, title: "Very low link speed",
            detail:
              "The Wi-Fi link negotiated only \(Int(rate)) Mbps even though the signal is not weak. Check for an old router setting, 2.4 GHz-only mode or interference."
          ))
      } else if rate < 54 {
        findings.append(
          .init(
            id: "rate:low", severity: .notice, title: "Low link speed",
            detail: "The Wi-Fi link negotiated \(Int(rate)) Mbps."))
      }
    }
    return findings
  }

  // MARK: Band and channel width

  static func bandFindings(_ reading: WiFiReading, nearby: [NearbyWiFi]) -> [WiFiFinding] {
    var findings: [WiFiFinding] = []
    guard reading.band == "2.4 GHz" else { return findings }
    if let ssid = reading.ssid, !ssid.isEmpty,
      let better = nearby.first(where: {
        $0.ssid == ssid && $0.band != nil && $0.band != "2.4 GHz" && $0.bssid != reading.bssid
          && ($0.rssi ?? -100) >= -72
      })
    {
      let band = better.band ?? "5 GHz"
      findings.append(
        .init(
          id: "band:prefer-5ghz", severity: .notice, title: "A faster band is available",
          detail:
            "This Mac is on 2.4 GHz, but the same network is also visible on \(band) with a good signal (\(better.rssi ?? 0) dBm). Joining that band is usually faster and less crowded."
        ))
    }
    if let width = reading.widthMHz, width >= 40 {
      findings.append(
        .init(
          id: "band:wide-2g", severity: .notice, title: "Wide channel on 2.4 GHz",
          detail:
            "A \(width) MHz channel on 2.4 GHz overlaps many neighbouring networks. 20 MHz is more reliable there."
        ))
    }
    return findings
  }

  // MARK: Channel congestion

  /// Whether two channels on the same band interfere. 2.4 GHz channels are 5 MHz apart but
  /// about 20 MHz wide, so channels up to 4 apart overlap; 5/6 GHz channels only collide when equal.
  static func overlaps(_ a: Int, _ b: Int, band: String) -> Bool {
    band == "2.4 GHz" ? abs(a - b) <= 4 : a == b
  }

  static func congestion(on channel: Int, band: String, nearby: [NearbyWiFi], excluding bssid: String?)
    -> Int
  {
    nearby.filter {
      $0.band == band && $0.bssid != bssid && ($0.rssi ?? -100) >= weakSignal
        && ($0.channel.map { overlaps($0, channel, band: band) } ?? false)
    }.count
  }

  static func congestionFindings(_ reading: WiFiReading, nearby: [NearbyWiFi]) -> [WiFiFinding] {
    guard let channel = reading.channel, let band = reading.band, band != "Unknown",
      !nearby.isEmpty
    else { return [] }
    let crowd = congestion(on: channel, band: band, nearby: nearby, excluding: reading.bssid)
    guard crowd >= 3 else { return [] }
    var detail =
      "\(crowd) other networks with a usable signal overlap channel \(channel) on \(band)."
    if band == "2.4 GHz" {
      let best = [1, 6, 11].min {
        congestion(on: $0, band: band, nearby: nearby, excluding: reading.bssid)
          < congestion(on: $1, band: band, nearby: nearby, excluding: reading.bssid)
      }
      if let best, best != channel,
        congestion(on: best, band: band, nearby: nearby, excluding: reading.bssid) < crowd
      {
        detail +=
          " Channel \(best) looks quieter. Changing it is a router setting, not something this Mac can do."
      }
    }
    return [
      .init(
        id: "channel:crowded", severity: crowd >= 5 ? .warning : .notice,
        title: "Crowded Wi-Fi channel", detail: detail)
    ]
  }

  // MARK: Which layer is failing

  public static func diagnoseLayer(checks: [ConnectionCheck], gatewayLatency: LatencyReport? = nil)
    -> LayerDiagnosis
  {
    func result(_ id: String) -> Bool? { checks.first { $0.id == id }?.succeeded }
    let gateway = result("Gateway ICMP")
    let dns = result("DNS resolution")
    let tcp = result("TCP connection")

    let gatewayLossy = (gatewayLatency?.lossPercent ?? 0) >= 20
    if gateway == false || gatewayLossy {
      return .init(
        layer: .localLink,
        summary:
          "The Mac cannot reliably reach its own router. The problem is between this Mac and the router: Wi-Fi signal, interference, or the router itself. Restarting the router or moving closer is the first thing to try. Some routers ignore ping, so check the signal findings above before concluding."
      )
    }
    guard gateway == true else {
      return .init(layer: .unknown, summary: "The router could not be checked, so the failing layer is unknown.")
    }
    if dns == false {
      return .init(
        layer: .dns,
        summary:
          "The router answers but names do not resolve. Try a different DNS server (for example 1.1.1.1 or 8.8.8.8) before blaming Wi-Fi."
      )
    }
    if tcp == false {
      return .init(
        layer: .upstream,
        summary:
          "The router answers but the destination does not. Wi-Fi is fine; the issue is the router's internet connection, your provider, or the remote service."
      )
    }
    if tcp == true {
      return .init(
        layer: .healthy,
        summary: "The router, name resolution and a connection to the destination all work.")
    }
    return .init(layer: .unknown, summary: "Not enough checks ran to say where a problem would be.")
  }

  static func layerTitle(_ layer: NetworkLayer) -> String {
    switch layer {
    case .localLink: "Problem between this Mac and the router"
    case .upstream: "Problem beyond the router"
    case .dns: "Problem with name resolution (DNS)"
    case .healthy: "Connection checks passed"
    case .unknown: "Layer unknown"
    }
  }
}

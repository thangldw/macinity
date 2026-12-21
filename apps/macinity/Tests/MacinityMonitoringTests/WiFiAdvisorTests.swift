import Foundation
import XCTest

@testable import MacinityMonitoring

final class WiFiAdvisorTests: XCTestCase {
  func reading(rssi: Int? = -55, noise: Int? = -92, channel: Int? = 36, band: String? = "5 GHz",
               width: Int? = 80, rate: Double? = 600, ssid: String? = "Home", bssid: String? = "aa:aa") -> WiFiReading {
    WiFiReading(interface: "en0", ssid: ssid, bssid: bssid, rssi: rssi, noise: noise, channel: channel,
                band: band, widthMHz: width, transmitMbps: rate)
  }
  func net(_ ch: Int, _ band: String, _ rssi: Int, ssid: String? = "Other", bssid: String) -> NearbyWiFi {
    NearbyWiFi(security: "WPA2", id: bssid, ssid: ssid, bssid: bssid, channel: ch, band: band, rssi: rssi, noise: nil)
  }
  func check(_ id: String, _ ok: Bool?) -> ConnectionCheck {
    ConnectionCheck(id: id, target: "t", succeeded: ok, durationMilliseconds: 1, detail: "")
  }
  func ids(_ f: [WiFiFinding]) -> Set<String> { Set(f.map(\.id)) }

  func testHealthyLinkProducesNoFindings() {
    XCTAssertTrue(WiFiAdvisor.analyze(.init(reading: reading())).isEmpty)
  }

  func testWeakSignalAndLowSNRAreWarnings() {
    let f = WiFiAdvisor.analyze(.init(reading: reading(rssi: -80, noise: -90)))
    XCTAssertTrue(ids(f).isSuperset(of: ["signal:weak", "snr:poor"]))
    XCTAssertEqual(f.first?.severity, .warning)
  }

  func testRedactedValuesAreUnknownNotProblems() {
    let f = WiFiAdvisor.analyze(.init(reading: reading(rssi: nil, noise: nil, rate: nil, ssid: nil, bssid: nil)))
    XCTAssertTrue(f.isEmpty)
  }

  func testSuggestsFiveGHzWhenSameNetworkIsVisibleThere() {
    let r = reading(rssi: -60, channel: 6, band: "2.4 GHz", width: 20, ssid: "Home", bssid: "aa:01")
    let nearby = [net(36, "5 GHz", -58, ssid: "Home", bssid: "aa:02")]
    XCTAssertTrue(ids(WiFiAdvisor.analyze(.init(reading: r, nearby: nearby))).contains("band:prefer-5ghz"))
    let weakFive = [net(36, "5 GHz", -85, ssid: "Home", bssid: "aa:02")]
    XCTAssertFalse(ids(WiFiAdvisor.analyze(.init(reading: r, nearby: weakFive))).contains("band:prefer-5ghz"))
  }

  func testWideChannelOnTwoPointFourIsFlagged() {
    let r = reading(channel: 6, band: "2.4 GHz", width: 40)
    XCTAssertTrue(ids(WiFiAdvisor.analyze(.init(reading: r))).contains("band:wide-2g"))
  }

  func testCongestionCountsOverlappingChannelsAndSuggestsQuieterOne() {
    let r = reading(rssi: -50, channel: 6, band: "2.4 GHz", width: 20, bssid: "me")
    let nearby = (0..<5).map { net(6 + ($0 % 2), "2.4 GHz", -60, bssid: "n\($0)") }
      + [net(6, "2.4 GHz", -90, bssid: "far"), net(11, "5 GHz", -40, bssid: "5g")]
    let f = WiFiAdvisor.analyze(.init(reading: r, nearby: nearby))
    let crowded = f.first { $0.id == "channel:crowded" }
    XCTAssertEqual(crowded?.severity, .warning)
    XCTAssertTrue(crowded?.detail.contains("5 other networks") == true)
    XCTAssertTrue(crowded?.detail.contains("Channel 1 looks quieter") == true)
  }

  func testFiveGHzOnlyCollidesOnSameChannel() {
    XCTAssertTrue(WiFiAdvisor.overlaps(36, 36, band: "5 GHz"))
    XCTAssertFalse(WiFiAdvisor.overlaps(36, 40, band: "5 GHz"))
    XCTAssertTrue(WiFiAdvisor.overlaps(1, 5, band: "2.4 GHz"))
    XCTAssertFalse(WiFiAdvisor.overlaps(1, 6, band: "2.4 GHz"))
  }

  func testLayerDiagnosis() {
    let g = "Gateway ICMP", d = "DNS resolution", t = "TCP connection"
    func layer(_ a: Bool?, _ b: Bool?, _ c: Bool?) -> NetworkLayer {
      WiFiAdvisor.diagnoseLayer(checks: [check(g, a), check(d, b), check(t, c)]).layer
    }
    XCTAssertEqual(layer(false, false, false), .localLink)
    XCTAssertEqual(layer(true, true, false), .upstream)
    XCTAssertEqual(layer(true, false, true), .dns)
    XCTAssertEqual(layer(true, true, true), .healthy)
    XCTAssertEqual(layer(nil, true, true), .unknown)
    XCTAssertEqual(WiFiAdvisor.diagnoseLayer(checks: []).layer, .unknown)
  }

  func testLossyGatewayPointsAtLocalLinkEvenIfPingSucceeded() {
    let lossy = LatencyReport(
      target: "gw", observedAt: Date(), samples: [], transmitted: 10, received: 6, exitStatus: 0)
    let diagnosis = WiFiAdvisor.diagnoseLayer(
      checks: [check("Gateway ICMP", true), check("TCP connection", true)], gatewayLatency: lossy)
    XCTAssertEqual(diagnosis.layer, .localLink)
  }

  func testFindingsAreSortedMostSevereFirst() {
    let f = WiFiAdvisor.analyze(
      .init(
        reading: reading(rssi: -70, noise: -90, channel: 6, band: "2.4 GHz", width: 40),
        checks: [check("Gateway ICMP", false)]))
    XCTAssertEqual(f.map(\.severity), f.map(\.severity).sorted(by: >))
    XCTAssertEqual(f.first?.severity, .warning)
  }
}

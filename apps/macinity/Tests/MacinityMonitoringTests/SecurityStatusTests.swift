import Foundation
import XCTest

@testable import MacinityMonitoring

final class SecurityStatusTests: XCTestCase {
  private let now = Date(timeIntervalSince1970: 1_800_000_000)

  func testFileVault() {
    XCTAssertEqual(SecurityStatus.fileVault("FileVault is On.\n").state, .ok)
    let off = SecurityStatus.fileVault("FileVault is Off.")
    XCTAssertEqual(off.state, .bad)
    XCTAssertTrue(off.advice.contains("Turn on"))
    XCTAssertEqual(
      SecurityStatus.fileVault("Encryption in progress: Percent completed = 12").state, .warning)
    XCTAssertEqual(SecurityStatus.fileVault(nil).state, .unknown)
    XCTAssertEqual(SecurityStatus.fileVault("???").state, .unknown)
  }

  func testGatekeeperAndSIP() {
    XCTAssertEqual(SecurityStatus.gatekeeper("assessments enabled").state, .ok)
    XCTAssertEqual(SecurityStatus.gatekeeper("assessments disabled").state, .bad)
    XCTAssertEqual(SecurityStatus.sip("System Integrity Protection status: enabled.").state, .ok)
    XCTAssertEqual(SecurityStatus.sip("System Integrity Protection status: disabled.").state, .bad)
    XCTAssertEqual(
      SecurityStatus.sip(
        "System Integrity Protection status: unknown (Custom Configuration).\nConfiguration:\n\tApple Internal: disabled\n"
      ).state, .warning)
    XCTAssertEqual(SecurityStatus.sip("").state, .unknown)
  }

  func testFirewall() {
    let on = SecurityStatus.firewall(
      state: "Firewall is enabled. (State = 1)", stealth: "Firewall stealth mode is on")
    XCTAssertEqual(on.state, .ok)
    XCTAssertTrue(on.detail.contains("Stealth"))
    XCTAssertEqual(
      SecurityStatus.firewall(state: "Firewall is disabled. (State = 0)", stealth: nil).state, .warning)
    XCTAssertEqual(SecurityStatus.firewall(state: nil, stealth: nil).state, .unknown)
  }

  func testUpdates() {
    func check(_ pending: Int?, _ days: Double?, _ auto: Bool?) -> SecurityCheck {
      SecurityStatus.updates(
        pending: pending, lastCheck: days.map { now.addingTimeInterval(-$0 * 86_400) },
        automaticCritical: auto, now: now)
    }
    XCTAssertEqual(check(0, 1, true).state, .ok)
    XCTAssertTrue(check(2, 0, true).detail.contains("2 software updates"))
    XCTAssertTrue(check(1, 0, true).detail.contains("1 software update waiting"))
    let stale = check(0, 20, true)
    XCTAssertEqual(stale.state, .warning)
    XCTAssertTrue(stale.detail.contains("20 days"))
    XCTAssertEqual(check(0, 0, false).state, .warning)
    XCTAssertEqual(check(nil, nil, nil).state, .unknown)
  }

  func testOverallIsTheWorstState() {
    let checks = [SecurityStatus.fileVault("FileVault is On."), SecurityStatus.gatekeeper("assessments disabled")]
    XCTAssertEqual(SecurityStatus.overall(checks), .bad)
    XCTAssertEqual(SecurityStatus.overall([]), .unknown)
  }

  func testStatusCommandsAreFixedReadOnlyQueries() throws {
    for command in [
      UtilityCommand.fileVaultStatus, .gatekeeperStatus, .sipStatus, .firewallState, .firewallStealth,
    ] {
      let spec = try command.specification
      XCTAssertFalse(spec.path.contains("sudo"))
      XCTAssertTrue(["status", "--status", "--getglobalstate", "--getstealthmode"].contains(spec.arguments.first ?? ""))
    }
  }
}

import Foundation
import MacinityMonitoring
import MacinityStorage
import XCTest

@testable import Macinity
@testable import MacinityCore

final class HealthCheckupTests: XCTestCase {
  func testUnreadableThingsAreNeverReportedAsFine() {
    let items = [
      HealthCheckup.disk(nil), HealthCheckup.protection([]), HealthCheckup.battery(nil),
      HealthCheckup.heat(nil), HealthCheckup.speed(cpu: nil, memory: nil),
    ]
    XCTAssertTrue(items.allSatisfy { $0.state == .unknown })
    XCTAssertEqual(HealthCheckup.headline(items, checking: false).title, "No problems found")
    XCTAssertEqual(HealthCheckup.headline(items, checking: true).title, "Checking your Mac…")
    let partly = [HealthCheckup.disk(.healthy), HealthCheckup.heat(nil)]
    XCTAssertNotEqual(HealthCheckup.headline(partly, checking: false).state, .good)
  }

  func testTheWorstItemDecidesTheHeadline() {
    let fine = [HealthCheckup.disk(.healthy), HealthCheckup.heat(.nominal)]
    XCTAssertEqual(HealthCheckup.headline(fine, checking: false).state, .good)
    XCTAssertEqual(
      HealthCheckup.headline(fine + [HealthCheckup.disk(.low)], checking: false).state, .attention)
    XCTAssertEqual(
      HealthCheckup.headline(fine + [HealthCheckup.disk(.critical), HealthCheckup.heat(nil)],
        checking: true).state, .problem)
  }

  func testProtectionAdviceComesFromTheWorstCheck() {
    let item = HealthCheckup.protection([
      SecurityStatus.gatekeeper("assessments enabled"), SecurityStatus.fileVault("FileVault is Off."),
    ])
    XCTAssertEqual(item.state, .problem)
    XCTAssertEqual(item.advice, SecurityStatus.fileVault("FileVault is Off.").advice)
  }

  func testNormalWearAndWarmthRaiseNoAlarm() {
    let worn = BatteryAdvisor.advise(maximumCapacity: 83, cycles: 202, condition: "Normal")
    XCTAssertEqual(HealthCheckup.battery(worn).state, .good)
    XCTAssertEqual(HealthCheckup.heat(.fair).state, .good)
    XCTAssertEqual(HealthCheckup.speed(cpu: 95, memory: .normal).state, .attention)
    XCTAssertEqual(HealthCheckup.speed(cpu: 5, memory: .critical).state, .attention)
  }

  // MARK: Sentences built with values

  private func table(_ language: String) throws -> [String: String] {
    let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
      .deletingLastPathComponent()
      .appendingPathComponent("Resources/\(language).lproj/Localizable.strings")
    return try XCTUnwrap(NSDictionary(contentsOf: url) as? [String: String])
  }

  func testValuesAndJoinedSentencesAreTranslated() throws {
    let vi = try table("vi")
    let compose = { (text: String) in L10n.compose(text) { vi[$0] } }
    XCTAssertEqual(compose("3 software updates waiting."), "Có 3 bản cập nhật phần mềm đang chờ.")
    XCTAssertEqual(
      compose("The firewall is on. Stealth mode is on."),
      "Tường lửa đang bật. Chế độ ẩn đang bật.")
    XCTAssertEqual(compose("Weak signal 40% of the time"), "Sóng yếu 40% thời gian")
    XCTAssertNil(compose("The firewall is on. Something never written down."))
    let ja = try table("ja")
    XCTAssertEqual(
      L10n.compose("Slow for about 5 min of 60") { ja[$0] }, "60分のうち約5分間遅い状態でした")
  }

  func testVietnameseSentencesReachTheOtherLanguages() throws {
    let en = try table("en")
    let compose = { (text: String) in L10n.compose(text) { en[$0] } }
    XCTAssertEqual(
      compose("Đã chuyển 3 tệp (12 MB) vào Trash."), "Moved 3 files (12 MB) to the Trash.")
    // Neighbouring sentences are translated one by one, not swallowed as a value.
    XCTAssertEqual(
      compose("Bỏ qua 3 tệp chưa tải lên xong. 2 tệp gặp lỗi."),
      "Skipped 3 files that have not finished uploading. 2 files had errors.")
    // One error per line, and an unknown line stays as it is.
    XCTAssertEqual(
      compose("a b.txt: đường dẫn không an toàn\nsomething else"),
      "a b.txt: unsafe path\nsomething else")
    XCTAssertEqual(
      compose("Không thể lưu baseline: Đã hủy quét."),
      "Could not save the baseline: Scan cancelled.")
    XCTAssertNil(compose("hoàn toàn không có trong bảng"))
  }

  func testEverySentenceTheAdvisorsBuildIsTranslated() throws {
    let reading = WiFiAdvisor.analyze(
      WiFiAdvisorInput(reading: nil, checks: []))
    XCTAssertTrue(reading.isEmpty)
    let now = Date()
    let samples = (0..<30).map { index in
      SlowSample(
        at: now.addingTimeInterval(Double(-index) * 3600), cpu: 95, pressure: "critical",
        thermal: "serious",
        top: [
          SlowProcess(name: "mds_stores", cpu: 90, residentMB: 500),
          SlowProcess(name: "bird", cpu: 40, residentMB: 200),
        ])
    }
    var texts = SlownessAnalysis.notes(SlownessAnalysis.analyze(samples, now: now))
      .flatMap { [$0.title, $0.detail] }
    for days in [1.0, 30] {
      for pending in [0, 1, 4] {
        let check = SecurityStatus.updates(
          pending: pending, lastCheck: now.addingTimeInterval(-days * 86_400),
          automaticCritical: false, now: now)
        texts += [check.title, check.detail, check.advice]
      }
    }
    XCTAssertGreaterThan(texts.count, 20)
    for language in ["vi", "ja", "zh-Hans"] {
      let words = try table(language)
      for text in texts where !text.isEmpty {
        XCTAssertNotNil(L10n.compose(text) { words[$0] }, "\(language): \(text)")
      }
    }
  }
}

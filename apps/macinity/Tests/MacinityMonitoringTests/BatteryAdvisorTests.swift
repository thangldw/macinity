import XCTest

@testable import MacinityMonitoring

final class BatteryAdvisorTests: XCTestCase {
  private func interval(_ state: String, hours: Double, level: Double, start: Double = 0)
    -> BatteryHistoryInterval
  {
    let begin = Date(timeIntervalSince1970: start)
    return BatteryHistoryInterval(
      start: begin, end: begin.addingTimeInterval(hours * 3600), state: state, startLevel: level,
      endLevel: level)
  }

  func testHealthyBatteryIsGood() {
    let advice = BatteryAdvisor.advise(maximumCapacity: 94, cycles: 120, condition: "Normal")
    XCTAssertEqual(advice.verdict, .good)
    XCTAssertTrue(advice.findings.isEmpty)
  }

  func testCapacityThresholds() {
    XCTAssertEqual(BatteryAdvisor.advise(maximumCapacity: 85, cycles: nil, condition: nil).verdict, .good)
    XCTAssertEqual(BatteryAdvisor.advise(maximumCapacity: 84, cycles: nil, condition: nil).verdict, .watch)
    XCTAssertEqual(BatteryAdvisor.advise(maximumCapacity: 80, cycles: nil, condition: nil).verdict, .watch)
    XCTAssertEqual(BatteryAdvisor.advise(maximumCapacity: 79, cycles: nil, condition: nil).verdict, .service)
  }

  func testServiceConditionWinsOverGoodCapacity() {
    let advice = BatteryAdvisor.advise(maximumCapacity: 95, cycles: 50, condition: "Service Recommended")
    XCTAssertEqual(advice.verdict, .service)
    XCTAssertTrue(advice.findings.contains { $0.id == "condition" })
  }

  func testCycleWarnings() {
    XCTAssertEqual(BatteryAdvisor.advise(maximumCapacity: 95, cycles: 799, condition: nil).verdict, .good)
    XCTAssertEqual(BatteryAdvisor.advise(maximumCapacity: 95, cycles: 800, condition: nil).verdict, .watch)
    let atLimit = BatteryAdvisor.advise(maximumCapacity: 95, cycles: 1_000, condition: nil)
    XCTAssertEqual(atLimit.findings.first { $0.id == "cycles" }?.severity, .warning)
  }

  func testNoDataIsUnknownNotGood() {
    let advice = BatteryAdvisor.advise(maximumCapacity: nil, cycles: nil, condition: nil)
    XCTAssertEqual(advice.verdict, .unknown)
  }

  func testPluggedAtFullChargeTipNeedsEnoughObservedTime() {
    let short = [interval("External power (not charging)", hours: 10, level: 100)]
    XCTAssertNil(
      BatteryAdvisor.advise(maximumCapacity: 95, cycles: 10, condition: nil, intervals: short)
        .findings.first { $0.id == "pluggedHigh" })
    let long = [
      interval("External power (not charging)", hours: 20, level: 100),
      interval("External power (not charging)", hours: 10, level: 100, start: 200_000),
      interval("Discharging", hours: 4, level: 60, start: 400_000),
    ]
    XCTAssertNotNil(
      BatteryAdvisor.advise(maximumCapacity: 95, cycles: 10, condition: nil, intervals: long)
        .findings.first { $0.id == "pluggedHigh" })
  }

  func testMostlyOnBatteryGivesNoPluggedTip() {
    let intervals = [
      interval("Discharging", hours: 30, level: 50),
      interval("External power (not charging)", hours: 5, level: 100, start: 200_000),
    ]
    XCTAssertNil(
      BatteryAdvisor.advise(maximumCapacity: 95, cycles: 10, condition: nil, intervals: intervals)
        .findings.first { $0.id == "pluggedHigh" })
  }
}

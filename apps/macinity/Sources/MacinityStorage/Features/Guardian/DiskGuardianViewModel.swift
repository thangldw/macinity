import Foundation
import MacinityCore
import SwiftUI

@MainActor
final class DiskGuardianViewModel: ObservableObject {
  @Published private(set) var report: GuardianReport?
  @Published private(set) var isScanning = false

  private let guardian: DiskGuardian

  init(guardian: DiskGuardian = DiskGuardian()) {
    self.guardian = guardian
  }

  var recommendations: [GuardianRecommendation] {
    report.map(GuardianAdvisor.recommendations(for:)) ?? []
  }

  /// Total the listed steps could free, without counting the same bytes twice.
  var potentialBytes: Int64 { recommendations.reduce(0) { $0 + $1.bytes } }

  func scan() {
    guard !isScanning else { return }
    isScanning = true
    ScanActivityRegistry.shared.begin()
    let guardian = self.guardian
    Task {
      let result = await guardian.report()
      report = result
      isScanning = false
      ScanActivityRegistry.shared.end()
    }
  }
}

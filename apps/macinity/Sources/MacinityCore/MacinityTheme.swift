import AppKit
import SwiftUI

/// Shared native appearance for monitoring and legacy management workspaces.
public enum MacinityTheme {
  // Sage palette shared with thangldw.github.io (DESIGN.md "Portfolio palette (sage)").
  public static let canvas: Color = adaptive(light: 0xFAF8F5, dark: 0x121713)
  public static let surface: Color = adaptive(light: 0xFFFFFF, dark: 0x1A211C)
  public static let sidebar: Color = adaptive(light: 0xF4F2EE, dark: 0x161D18)
  public static let accent: Color = adaptive(light: 0x4D735B, dark: 0x8CC0A0)
  public static let accentSoft: Color = adaptive(light: 0xEAF2EC, dark: 0x1F2F25)
  /// Fill for prominent buttons; white text stays above 5:1 in both modes.
  public static var action: Color { Color(red: 77.0 / 255, green: 115.0 / 255, blue: 91.0 / 255) }
  public static let hero: Color = adaptive(light: 0x476B54, dark: 0x2F4A3A)
  public static let ink: Color = adaptive(light: 0x1F2A23, dark: 0xE7ECE8)
  public static let secondary: Color = adaptive(light: 0x4D5750, dark: 0xB4BFB7)
  public static let border: Color = adaptive(light: 0xE4E0D8, dark: 0x2C3730)

  // Pastel status tones. Each ink meets WCAG AA on its own fill and on the surface.
  public static let positive: Color = adaptive(light: 0x2E7D46, dark: 0x8FDCA1)
  public static let positiveFill: Color = adaptive(light: 0xF0FAF3, dark: 0x16271B)
  public static let positiveLine: Color = adaptive(light: 0xCDEBD6, dark: 0x284631)
  public static let caution: Color = adaptive(light: 0x8F6512, dark: 0xECC970)
  public static let cautionFill: Color = adaptive(light: 0xFEFAEA, dark: 0x29240F)
  public static let cautionLine: Color = adaptive(light: 0xF3E5B5, dark: 0x4A3F17)
  public static let critical: Color = adaptive(light: 0xB04A4A, dark: 0xF0A8A8)
  public static let criticalFill: Color = adaptive(light: 0xFCF2F2, dark: 0x2A1D1D)
  public static let criticalLine: Color = adaptive(light: 0xF4DADA, dark: 0x4A2E2E)
  public static let info: Color = adaptive(light: 0x2F6AA3, dark: 0x9CC7F0)
  public static let infoFill: Color = adaptive(light: 0xF4F9FF, dark: 0x172331)
  public static let infoLine: Color = adaptive(light: 0xD6E6F7, dark: 0x2A3E55)

  /// Fixed deep tones for filled tiles that carry white text (each above 5:1 with white).
  public static let tileSeries: [Color] = [
    0x4D735B, 0x2F6AA3, 0x8F6512, 0xB04A4A, 0x2E7D46, 0x3F604B, 0x6A5A8C,
  ].map { hex in
    Color(red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255,
      blue: Double(hex & 255) / 255)
  }

  public static let surfaceRadius: CGFloat = 20
  public static let compactRadius: CGFloat = 12

  private static func adaptive(light: UInt32, dark: UInt32) -> Color {
    Color(
      nsColor: NSColor(name: nil) { appearance in
        let hex = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
        return NSColor(
          calibratedRed: Double((hex >> 16) & 255) / 255,
          green: Double((hex >> 8) & 255) / 255,
          blue: Double(hex & 255) / 255, alpha: 1)
      })
  }
}

extension View {
  public func macinitySurface(padding: CGFloat = 20) -> some View {
    self.padding(padding)
      .background {
        // Shadow sits on the shape only so text inside the surface stays crisp.
        RoundedRectangle(cornerRadius: MacinityTheme.surfaceRadius)
          .fill(MacinityTheme.surface)
          .shadow(color: Color.black.opacity(0.04), radius: 1, y: 1)
      }
      .overlay {
        RoundedRectangle(cornerRadius: MacinityTheme.surfaceRadius)
          .stroke(MacinityTheme.border, lineWidth: 1)
          .allowsHitTesting(false)
      }
  }

  /// Soft pastel card used for grouped status content (fill, matching line, rounded 18pt).
  public func macinityToneCard(fill: Color, line: Color, padding: CGFloat = 16) -> some View {
    self.padding(padding)
      .background(fill, in: RoundedRectangle(cornerRadius: 18))
      .overlay {
        RoundedRectangle(cornerRadius: 18).stroke(line, lineWidth: 1).allowsHitTesting(false)
      }
  }
}

public enum AppAppearance: String, CaseIterable, Identifiable {
  case system, light, dark
  public static let storageKey = "toolbox.appearance"
  public var id: String { rawValue }
  public var scheme: ColorScheme? {
    switch self {
    case .system: nil
    case .light: .light
    case .dark: .dark
    }
  }
  public var title: String {
    switch self {
    case .system: L10n.text("System")
    case .light: L10n.text("Light")
    case .dark: L10n.text("Dark")
    }
  }
}

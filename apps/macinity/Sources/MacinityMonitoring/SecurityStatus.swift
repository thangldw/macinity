import Foundation

public enum SecurityState: Int, Comparable, Sendable {
  case ok
  case unknown
  case warning
  case bad

  public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

public struct SecurityCheck: Identifiable, Sendable, Equatable {
  public let id: String
  public let title: String
  public let state: SecurityState
  /// What macOS reported, in plain words.
  public let detail: String
  /// What to do about it; empty when nothing is needed.
  public let advice: String
  /// System Settings pane that changes this setting, when there is one.
  public let settingsURL: String?
}

/// Turns the output of macOS's own status tools into plain-language checks. Parsing is pure so
/// every wording can be tested; reading is read-only and needs no administrator rights.
public enum SecurityStatus {
  public static func fileVault(_ output: String?) -> SecurityCheck {
    let text = (output ?? "").lowercased()
    let state: SecurityState
    let detail: String
    var advice = ""
    if text.contains("filevault is on") {
      state = .ok
      detail = "FileVault is on: the disk is encrypted."
    } else if text.contains("encryption in progress") || text.contains("decryption in progress") {
      state = .warning
      detail = "FileVault is still encrypting or decrypting the disk."
      advice = "Leave the Mac on and plugged in until it finishes."
    } else if text.contains("filevault is off") {
      state = .bad
      detail = "FileVault is off: anyone with this Mac's disk can read your files."
      advice = "Turn on FileVault. Keep the recovery key somewhere safe."
    } else {
      state = .unknown
      detail = "Could not read FileVault status."
    }
    return SecurityCheck(
      id: "filevault", title: "Disk encryption (FileVault)", state: state, detail: detail,
      advice: advice,
      settingsURL: state == .ok ? nil : "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension")
  }

  public static func gatekeeper(_ output: String?) -> SecurityCheck {
    let text = (output ?? "").lowercased()
    let state: SecurityState
    let detail: String
    var advice = ""
    if text.contains("assessments enabled") {
      state = .ok
      detail = "Gatekeeper is on: macOS checks apps before they open."
    } else if text.contains("assessments disabled") {
      state = .bad
      detail = "Gatekeeper is off: apps from anywhere can open without a check."
      advice = "Turn Gatekeeper back on unless you turned it off on purpose."
    } else {
      state = .unknown
      detail = "Could not read Gatekeeper status."
    }
    return SecurityCheck(
      id: "gatekeeper", title: "App checks (Gatekeeper)", state: state, detail: detail,
      advice: advice,
      settingsURL: state == .ok ? nil : "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension")
  }

  public static func sip(_ output: String?) -> SecurityCheck {
    let text = (output ?? "").lowercased()
    let state: SecurityState
    let detail: String
    var advice = ""
    if text.contains("custom configuration") {
      state = .warning
      detail = "System Integrity Protection has a custom, partly relaxed configuration."
      advice = "Restore the default in Recovery with csrutil enable unless you changed it on purpose."
    } else if text.contains("status: disabled") || text.contains("disabled.") {
      state = .bad
      detail = "System Integrity Protection is off: system files are not protected from changes."
      advice = "Turn it back on from Recovery (csrutil enable) unless you disabled it on purpose."
    } else if text.contains("status: enabled") || text.contains("enabled.") {
      state = .ok
      detail = "System Integrity Protection is on: system files are protected."
    } else {
      state = .unknown
      detail = "Could not read System Integrity Protection status."
    }
    return SecurityCheck(
      id: "sip", title: "System protection (SIP)", state: state, detail: detail, advice: advice,
      settingsURL: nil)
  }

  public static func firewall(state output: String?, stealth: String?) -> SecurityCheck {
    let text = (output ?? "").lowercased()
    let stealthOn = (stealth ?? "").lowercased().contains("stealth mode is on")
    let state: SecurityState
    var detail: String
    var advice = ""
    if text.contains("state = 1") || text.contains("state = 2") || text.contains("is enabled") {
      state = .ok
      detail = "The firewall is on."
      detail += stealthOn ? " Stealth mode is on." : ""
    } else if text.contains("state = 0") || text.contains("is disabled") {
      state = .warning
      detail = "The firewall is off: other devices on the network can try to connect to apps on this Mac."
      advice = "Turn it on, especially when using public Wi-Fi."
    } else {
      state = .unknown
      detail = "Could not read the firewall status."
    }
    return SecurityCheck(
      id: "firewall", title: "Firewall", state: state, detail: detail, advice: advice,
      settingsURL: state == .ok ? nil : "x-apple.systempreferences:com.apple.Network-Settings.extension")
  }

  /// `pending` and `lastCheck` come from the Software Update preferences, which macOS refreshes
  /// when it checks. They can be stale, so an old check is reported as such.
  public static func updates(
    pending: Int?, lastCheck: Date?, automaticCritical: Bool?, now: Date
  ) -> SecurityCheck {
    var state = SecurityState.ok
    var detail: String
    var advice = ""
    if let pending, pending > 0 {
      state = .warning
      detail =
        pending == 1 ? "1 software update waiting." : "\(pending) software updates waiting."
      advice = "Install updates: security fixes arrive through them."
    } else if pending == nil {
      state = .unknown
      detail = "Could not read the update status."
      return SecurityCheck(
        id: "updates", title: "Software updates", state: state, detail: detail, advice: advice,
        settingsURL: "x-apple.systempreferences:com.apple.Software-Update-Settings.extension")
    } else {
      detail = "No updates were waiting at the last check."
    }
    if let lastCheck {
      let days = Int(now.timeIntervalSince(lastCheck) / 86_400)
      if days >= 14 {
        state = max(state, .warning)
        detail += " The last check was \(days) days ago, so this may be out of date."
        advice = advice.isEmpty ? "Check for updates now." : advice
      }
    }
    if automaticCritical == false {
      state = max(state, .warning)
      detail += " Automatic security updates are off."
      advice = advice.isEmpty ? "Turn on automatic installation of security responses." : advice
    }
    return SecurityCheck(
      id: "updates", title: "Software updates", state: state, detail: detail, advice: advice,
      settingsURL: "x-apple.systempreferences:com.apple.Software-Update-Settings.extension")
  }

  public static func overall(_ checks: [SecurityCheck]) -> SecurityState {
    checks.map(\.state).max() ?? .unknown
  }

  /// Reads everything. Each command is independent: one failing leaves that check "unknown".
  public static func read(now: Date = Date()) -> [SecurityCheck] {
    func run(_ command: UtilityCommand) -> String? {
      (try? command.read()).map(\.text)
    }
    let domain = "/Library/Preferences/com.apple.SoftwareUpdate" as CFString
    func number(_ key: String) -> Int? {
      (CFPreferencesCopyAppValue(key as CFString, domain) as? NSNumber)?.intValue
    }
    let last = CFPreferencesCopyAppValue("LastSuccessfulDate" as CFString, domain) as? Date
    let critical = number("CriticalUpdateInstall").map { $0 != 0 }
    return [
      fileVault(run(.fileVaultStatus)),
      gatekeeper(run(.gatekeeperStatus)),
      sip(run(.sipStatus)),
      firewall(state: run(.firewallState), stealth: run(.firewallStealth)),
      updates(
        pending: number("LastUpdatesAvailable"), lastCheck: last, automaticCritical: critical,
        now: now),
    ]
  }
}

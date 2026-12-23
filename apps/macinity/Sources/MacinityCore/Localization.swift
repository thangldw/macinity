import Foundation

public enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
  case english = "en"
  case vietnamese = "vi"
  case japanese = "ja"
  case simplifiedChinese = "zh-Hans"

  public static let storageKey = "toolbox.appLanguage"
  public static let defaultLanguage = AppLanguage.english

  public var id: String { rawValue }
  public var locale: Locale { Locale(identifier: rawValue) }
  public var displayName: String {
    switch self {
    case .english: "English"
    case .vietnamese: "Tiếng Việt"
    case .japanese: "日本語"
    case .simplifiedChinese: "简体中文"
    }
  }
}

public enum L10n {
  private static let languageBundles: [AppLanguage: Bundle] = Dictionary(
    uniqueKeysWithValues: AppLanguage.allCases.compactMap { language in
      guard let path = Bundle.main.path(forResource: language.rawValue, ofType: "lproj"),
        let bundle = Bundle(path: path)
      else { return nil }
      return (language, bundle)
    })
  private static let phraseKeys = [
    "Application bundle thay đổi; kiểm tra version, Team ID và chữ ký.",
    "Kernel extension tác động ở mức hệ thống và cần được xem xét cẩn thận.",
    "LaunchDaemon mới có thể chạy nền với quyền hệ thống/root.",
    "Thành phần persistence có thể tự chạy khi đăng nhập hoặc trong nền.",
    "Thành phần đặc quyền hoặc system extension có thể chạy ngoài tiến trình ứng dụng.",
    "Macinity chỉ nhận .dmg, .pkg hoặc .app", "Install Trace đã lưu",
    "Không thể", "Đã phát hiện", "Đã chuyển", "Đã khôi phục", "Đã quét xong", "Đã quét",
    "Đã xử lý", "Đã bật", "Đã tắt", "Đã chọn", "Đã lưu", "Đã hủy", "Đang chụp",
    "Đang phân tích", "Đang chạy", "Không phát hiện", "Tìm thấy", "Có thể giải phóng",
    "Có thể xem xét", "mục vào Trash", "tệp vào Trash", "vào Trash", "thay đổi", "phiên",
    "ứng dụng", "tệp", "mục", "nhóm", "ảnh", "giờ", "đường dẫn", "không có", "thất bại", "hoàn tất",
    "đường dẫn không an toàn", "vị trí gốc đã có dữ liệu", "dự án",
    "không còn trong Trash", "nội dung đã thay đổi, thao tác bị hủy",
  ].sorted { $0.count > $1.count }

  /// Sentences built with a value inside. `%@` stands for the value in the English source;
  /// translations place the values with `%1$@`, `%2$@`… The localization lint keeps this in step
  /// with the code that builds the sentences.
  static let templates: [String] = [
    "%@ other networks with a usable signal overlap channel %@ on %@.",
    "%@ software updates waiting.",
    "%@ was busy during %@ slow minutes",
    "A %@ MHz channel on 2.4 GHz overlaps many neighbouring networks. 20 MHz is more reliable there.",
    "CPU was very high %@ min, memory pressure was raised %@ min and the Mac was running hot %@ min. A minute can count in more than one.",
    "Channel %@ looks quieter. Changing it is a router setting, not something this Mac can do.",
    "Connection dropped %@ times",
    "It keeps coming back (%@ different hours).",
    "It was holding about %@ MB of memory when the Mac was slow.",
    "It was using about %@% CPU when the Mac was slow.",
    "Keep recording for a while. Notes appear once there are at least %@ samples.",
    "Keep recording. Findings appear after at least %@ samples.",
    "SNR is %@ dB (%@ dB or more is comfortable). Interference may be limiting speed.",
    "SNR is %@ dB (below %@ dB). Noise or interference is close to the signal strength, which usually slows the connection.",
    "Signal is %@ dBm (at or below %@ dBm is weak). Move closer to the router or remove obstacles between you and it.",
    "Signal is %@ dBm. Usable, but large downloads and video calls may suffer.",
    "Signal was at or below %@ dBm for a large share of samples. Moving closer to the router or adding an access point is the usual fix.",
    "Slow for about %@ min of %@",
    "Switched access points %@ times",
    "The Wi-Fi link negotiated %@ Mbps.",
    "The Wi-Fi link negotiated only %@ Mbps even though the signal is not weak. Check for an old router setting, 2.4 GHz-only mode or interference.",
    "The last check was %@ days ago, so this may be out of date.",
    "This Mac is on 2.4 GHz, but the same network is also visible on %@ with a good signal (%@ dBm). Joining that band is usually faster and less crowded.",
    "Weak signal %@% of the time",
    "Weakest around %@:00",
    "Wi-Fi went from connected to disconnected %@ times in this period. Repeated drops usually point at the router, its channel, or interference rather than the Mac.",
  ]
  private static let templatePatterns: [(key: String, pattern: NSRegularExpression)] =
    templates.compactMap { key in
      let body = key.components(separatedBy: "%@").map(NSRegularExpression.escapedPattern)
        .joined(separator: "(.{1,80}?)")
      return (try? NSRegularExpression(pattern: "^" + body + "$")).map { (key, $0) }
    }

  /// Translates a sentence that carries values, or several known sentences joined by spaces.
  /// Returns nil unless every part is known, so a text is never half translated.
  static func compose(_ source: String, lookup: (String) -> String?) -> String? {
    if let exact = lookup(source) { return exact }
    let range = NSRange(source.startIndex..., in: source)
    for (key, pattern) in templatePatterns {
      guard let match = pattern.firstMatch(in: source, range: range), var result = lookup(key)
      else { continue }
      for index in stride(from: match.numberOfRanges - 1, to: 0, by: -1) {
        guard let value = Range(match.range(at: index), in: source) else { return nil }
        result = result.replacingOccurrences(of: "%\(index)$@", with: source[value])
      }
      return result
    }
    var end = source.endIndex
    while let stop = source.range(of: ". ", options: .backwards, range: source.startIndex..<end) {
      let head = String(source[..<source.index(after: stop.lowerBound)])
      if let first = compose(head, lookup: lookup),
        let rest = compose(String(source[stop.upperBound...]), lookup: lookup)
      {
        return first + " " + rest
      }
      end = stop.lowerBound
    }
    return nil
  }

  public static func text(_ source: String) -> String {
    let language =
      AppLanguage(
        rawValue: UserDefaults.standard.string(forKey: AppLanguage.storageKey)
          ?? AppLanguage.defaultLanguage.rawValue)
      ?? AppLanguage.defaultLanguage
    guard let bundle = languageBundles[language] else { return source }

    // An English translation may equal its key. A distinct missing value avoids
    // treating valid translations as misses and running the phrase fallback.
    let missing = "\u{001F}macinity-missing-localization\u{001F}"
    for table in ["Localizable", "Storage", "Changes"] {
      let localized = bundle.localizedString(forKey: source, value: missing, table: table)
      if localized != missing { return localized }
    }

    if language != .english, source.contains(" "),
      let composed = compose(
        source,
        lookup: { key in
          let value = bundle.localizedString(forKey: key, value: missing, table: "Localizable")
          return value == missing ? nil : value
        })
    {
      return composed
    }
    guard language != .vietnamese else { return source }
    return phraseKeys.reduce(source) { result, phrase in
      for table in ["Storage", "Changes"] {
        let translation = bundle.localizedString(forKey: phrase, value: phrase, table: table)
        if translation != phrase {
          return result.replacingOccurrences(of: phrase, with: translation)
        }
      }
      return result
    }
  }
}

public enum ByteCount {
  public static func string(_ bytes: Int64) -> String {
    guard bytes > 0 else { return "0 KB" }
    let formatter = ByteCountFormatter()
    formatter.allowedUnits = [.useKB, .useMB, .useGB, .useTB]
    formatter.countStyle = .file
    formatter.includesUnit = true
    formatter.isAdaptive = true
    return formatter.string(fromByteCount: bytes)
  }
}

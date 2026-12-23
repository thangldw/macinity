#!/usr/bin/env swift
import Foundation

let project = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let sources = project.appendingPathComponent("Sources")
let resources = project.appendingPathComponent("Resources")
let manager = FileManager.default

func strings(at url: URL) throws -> Set<String> {
  let data = try Data(contentsOf: url)
  let dictionary = try PropertyListSerialization.propertyList(from: data, format: nil)
  guard let values = dictionary as? [String: String] else {
    throw NSError(
      domain: "LocalizationLint", code: 1,
      userInfo: [NSLocalizedDescriptionKey: "Invalid strings dictionary: \(url.path)"])
  }
  return Set(values.keys)
}

let englishFiles = ["Localizable.strings", "Storage.strings", "Changes.strings"].map {
  resources.appendingPathComponent("en.lproj/\($0)")
}
let englishKeys = try englishFiles.reduce(into: Set<String>()) { result, url in
  result.formUnion(try strings(at: url))
}
let vietnameseKeys = try strings(
  at: resources.appendingPathComponent("vi.lproj/Localizable.strings"))
let expression = try NSRegularExpression(
  pattern: #"L10n\.text\(\s*\"((?:[^\"\\]|\\.)*)\""#,
  options: [.dotMatchesLineSeparators])
var literalKeys = Set<String>()

let enumerator = manager.enumerator(at: sources, includingPropertiesForKeys: nil)
while let url = enumerator?.nextObject() as? URL {
  guard url.pathExtension == "swift", let source = try? String(contentsOf: url, encoding: .utf8)
  else { continue }
  let range = NSRange(source.startIndex..., in: source)
  for match in expression.matches(in: source, range: range) {
    guard let capture = Range(match.range(at: 1), in: source) else { continue }
    let key = String(source[capture]).replacingOccurrences(of: #"\""#, with: #"""#)
    if !key.contains(#"\("#) { literalKeys.insert(key) }
  }
}

// These files build their sentences away from L10n.text, so a missing translation would show up as
// English on screen. Every sentence in them must exist in all four languages.
let sentenceFiles = [
  "MacinityMonitoring/SecurityStatus.swift", "MacinityMonitoring/WiFiAdvisor.swift",
  "MacinityMonitoring/WiFiHistory.swift", "MacinityMonitoring/SlownessHistory.swift",
  "MacinityMonitoring/BatteryAdvisor.swift", "Macinity/SecurityStatusView.swift",
  "Macinity/WiFiHistoryView.swift", "Macinity/WiFiHistoryViewModel.swift",
  "Macinity/SlownessHistoryViewModel.swift", "Macinity/HealthCheckup.swift",
  "Macinity/HealthCheckView.swift", "Macinity/HomeView.swift",
]
// Values reported by macOS and compared in code, never shown as they are.
let systemValues: Set<String> = [
  "Check Battery", "Service Battery", "Replace Now", "Replace Soon", "Gateway ICMP",
]

/// String literals of one line, with each interpolation written as %@.
func stringLiterals(in line: String) -> [String] {
  var result: [String] = []
  let characters = Array(line)
  var index = 0
  while index < characters.count {
    guard characters[index] == "\"" else {
      index += 1
      continue
    }
    index += 1
    var literal = ""
    while index < characters.count, characters[index] != "\"" {
      if characters[index] == "\\", index + 1 < characters.count {
        if characters[index + 1] == "(" {
          var depth = 1
          index += 2
          while index < characters.count, depth > 0 {
            depth += characters[index] == "(" ? 1 : characters[index] == ")" ? -1 : 0
            index += 1
          }
          literal += "%@"
        } else {
          literal.append(characters[index + 1])
          index += 2
        }
      } else {
        literal.append(characters[index])
        index += 1
      }
    }
    index += 1
    result.append(literal)
  }
  return result
}

let templateSource = try String(
  contentsOf: sources.appendingPathComponent("MacinityCore/Localization.swift"), encoding: .utf8)
let languageKeys = try ["en", "vi", "ja", "zh-Hans"].map { language in
  (language, try strings(at: resources.appendingPathComponent("\(language).lproj/Localizable.strings"))
    .union(language == "vi" ? [] : try strings(at: resources.appendingPathComponent("\(language).lproj/Storage.strings")))
    .union(language == "vi" ? [] : try strings(at: resources.appendingPathComponent("\(language).lproj/Changes.strings"))))
}
var sentences = Set<String>()
var sentenceProblems: [String] = []
for file in sentenceFiles {
  let source = try String(contentsOf: sources.appendingPathComponent(file), encoding: .utf8)
  for line in source.split(separator: "\n")
  where !line.drop(while: { $0 == " " }).hasPrefix("//") {
    for literal in stringLiterals(in: String(line)) {
      let text = literal.trimmingCharacters(in: .whitespaces)
      guard text.contains(" "), !systemValues.contains(text),
        text.first?.isUppercase == true || text.hasSuffix(".") || (text.hasPrefix("%@ ") && text.count > 12)
      else { continue }
      sentences.insert(text)
      if text.contains("%@"), !line.contains("format:"), !templateSource.contains("\"\(text)\"") {
        sentenceProblems.append("Missing from L10n.templates: \(text)")
      }
    }
  }
}
// Vietnamese sources are the base language of the storage and change modules: each one needs the
// other three languages, or people using those would see Vietnamese.
let vietnameseLetters = CharacterSet(charactersIn: "ăđơưạảãấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹ")
let notShown: Set<String> = ["ảnh chụp màn hình", "đ", "Đ"]
func generic(_ key: String) -> String {
  key.replacingOccurrences(of: "%lld", with: "%@").replacingOccurrences(of: "%d", with: "%@")
    .replacingOccurrences(of: "%%", with: "%")
}
let genericKeys = languageKeys.map { ($0.0, Set($0.1.map(generic))) }
var vietnameseCount = 0
for module in ["MacinityStorage", "MacinityChanges", "MacinityCore"] {
  let files = manager.enumerator(
    at: sources.appendingPathComponent(module), includingPropertiesForKeys: nil)
  while let url = files?.nextObject() as? URL {
    guard url.pathExtension == "swift", url.lastPathComponent != "Localization.swift" else { continue }
    for line in try String(contentsOf: url, encoding: .utf8).split(separator: "\n")
    where !line.drop(while: { $0 == " " }).hasPrefix("//") {
      for literal in stringLiterals(in: String(line)) {
        let text = generic(literal.trimmingCharacters(in: .whitespaces))
        guard text.lowercased().unicodeScalars.contains(where: vietnameseLetters.contains),
          !notShown.contains(text)
        else { continue }
        vietnameseCount += 1
        for (language, keys) in genericKeys where language != "vi" && !keys.contains(text) {
          sentenceProblems.append("Missing \(language) text: \(text)")
        }
      }
    }
  }
}
for text in sentences.sorted() {
  for (language, keys) in languageKeys where !keys.contains(text) {
    sentenceProblems.append("Missing \(language) sentence: \(text)")
  }
}

let missingEnglish = literalKeys.subtracting(englishKeys).sorted()
let asciiKeys = literalKeys.filter { $0.unicodeScalars.allSatisfy(\.isASCII) }
let missingVietnamese = Set(asciiKeys).subtracting(vietnameseKeys).sorted()
if !missingEnglish.isEmpty || !missingVietnamese.isEmpty || !sentenceProblems.isEmpty {
  for problem in sentenceProblems { fputs(problem + "\n", stderr) }
  for key in missingEnglish { fputs("Missing English key: \(key)\n", stderr) }
  for key in missingVietnamese { fputs("Missing Vietnamese key: \(key)\n", stderr) }
  exit(1)
}

print("PASS: \(vietnameseCount) Vietnamese texts have the other three languages")
print("PASS: \(sentences.count) composed sentences have all four languages")
print("PASS: \(literalKeys.count) literal L10n keys have English and Vietnamese coverage")

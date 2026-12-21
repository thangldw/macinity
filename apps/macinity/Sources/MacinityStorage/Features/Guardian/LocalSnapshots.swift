import Foundation

/// A Time Machine local snapshot on the startup volume. Its size is not exposed by macOS, so
/// none is claimed here.
struct LocalSnapshot: Sendable, Equatable, Identifiable {
  let date: Date
  var id: Date { date }
}

enum LocalSnapshotParser {
  /// Parses `tmutil listlocalsnapshotdates /` (or `listlocalsnapshots`) output. Any line holding
  /// a `YYYY-MM-DD-HHMMSS` stamp counts; headers and anything else are ignored.
  static func parse(_ output: String, calendar: Calendar = .current) -> [LocalSnapshot] {
    let parts = try? NSRegularExpression(pattern: #"(\d{4})-(\d{2})-(\d{2})-(\d{2})(\d{2})(\d{2})"#)
    var seen = Set<Date>()
    var result: [LocalSnapshot] = []
    for line in output.split(whereSeparator: \.isNewline) {
      let text = String(line)
      guard
        let match = parts?.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
        match.numberOfRanges == 7
      else { continue }
      let numbers = (1...6).compactMap { index -> Int? in
        Range(match.range(at: index), in: text).flatMap { Int(text[$0]) }
      }
      guard numbers.count == 6 else { continue }
      var components = DateComponents()
      components.year = numbers[0]
      components.month = numbers[1]
      components.day = numbers[2]
      components.hour = numbers[3]
      components.minute = numbers[4]
      components.second = numbers[5]
      guard (1...12).contains(numbers[1]), (1...31).contains(numbers[2]), numbers[3] < 24,
        numbers[4] < 60, numbers[5] < 60, let date = calendar.date(from: components),
        seen.insert(date).inserted
      else { continue }
      result.append(LocalSnapshot(date: date))
    }
    return result.sorted { $0.date < $1.date }
  }
}

enum LocalSnapshotReader {
  /// Read-only. Returns an empty list when `tmutil` is missing, slow or fails.
  static func list(timeout: TimeInterval = 10) async -> [LocalSnapshot] {
    await Task.detached(priority: .utility) { () -> [LocalSnapshot] in
      let process = Process()
      process.executableURL = URL(fileURLWithPath: "/usr/bin/tmutil")
      process.arguments = ["listlocalsnapshotdates", "/"]
      let pipe = Pipe()
      process.standardOutput = pipe
      process.standardError = FileHandle.nullDevice
      do { try process.run() } catch { return [] }
      let deadline = Date().addingTimeInterval(timeout)
      var data = Data()
      let reader = Task.detached { pipe.fileHandleForReading.readDataToEndOfFile() }
      while process.isRunning, Date() < deadline { try? await Task.sleep(nanoseconds: 50_000_000) }
      if process.isRunning {
        process.terminate()
        return []
      }
      data = await reader.value
      guard process.terminationStatus == 0 else { return [] }
      return LocalSnapshotParser.parse(String(decoding: data, as: UTF8.self))
    }.value
  }

  /// Thinning needs administrator rights, so Macinity shows the command instead of running it.
  static let thinCommand = "sudo tmutil thinlocalsnapshots / 9999999999 4"
}

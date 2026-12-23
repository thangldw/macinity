import CryptoKit
import Foundation
import ImageIO
import MacinityCore
import Vision

enum NoteImageKind: String, CaseIterable, Identifiable, Sendable {
  case screenshot, textPhoto, duplicate, damaged
  var id: String { rawValue }
}

struct NoteImage: Identifiable, Sendable, Equatable {
  let url: URL
  let bytes: Int64
  let modifiedAt: Date?
  var kinds: Set<NoteImageKind>
  var text: String = "" {
    didSet { searchKey = NoteImageRules.searchKey(text) }
  }
  private(set) var searchKey = ""
  var duplicateOf: String?
  var id: String { url.path }
  var snippet: String { String(text.prefix(160)).replacingOccurrences(of: "\n", with: " ") }
}

struct NoteImageScanResult: Sendable {
  let images: [NoteImage]
  let visited: Int
  let ocrCount: Int
  let truncated: Bool
  /// Images macOS failed to read; they may hold text that is missing from the list.
  var unreadable = 0
  func count(_ kind: NoteImageKind) -> Int { images.filter { $0.kinds.contains(kind) }.count }
}

/// Pure rules, kept apart from file and Vision access so they can be tested directly.
enum NoteImageRules {
  static let imageExtensions: Set<String> = [
    "png", "jpg", "jpeg", "heic", "heif", "gif", "tif", "tiff", "bmp", "webp",
  ]
  private static let screenshotPrefixes = [
    "screenshot", "screen shot", "ảnh chụp màn hình", "スクリーンショット", "截屏", "屏幕快照",
    "屏幕截图", "simulator screenshot", "cleanshot", "snip", "capture",
  ]

  static func isScreenshotName(_ filename: String) -> Bool {
    let lower = filename.lowercased()
    return screenshotPrefixes.contains { lower.hasPrefix($0) }
  }

  /// A photo with camera metadata is a real photo; it is not scanned for text.
  static func isCameraPhoto(properties: [CFString: Any]?) -> Bool {
    guard let tiff = properties?[kCGImagePropertyTIFFDictionary] as? [CFString: Any] else { return false }
    return tiff[kCGImagePropertyTIFFMake] != nil || tiff[kCGImagePropertyTIFFModel] != nil
  }

  /// Lets "hoa don" find "Hóa đơn", and ignores the spaces text recognition sometimes drops.
  static func searchKey(_ text: String) -> String {
    text.folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive], locale: nil)
      .replacingOccurrences(of: "đ", with: "d").replacingOccurrences(of: "Đ", with: "d")
      .filter { !$0.isWhitespace }
  }

  /// Chinese and Japanese say in one character what Latin scripts need several letters for, so
  /// a short memo in those languages must not fall under the length limit.
  static func weightedLength(_ text: String) -> Int {
    text.unicodeScalars.reduce(0) { total, scalar in
      switch scalar.value {
      case 0x3040...0x30FF, 0x3400...0x4DBF, 0x4E00...0x9FFF: total + 2
      default: total + 1
      }
    }
  }

  /// Text-heavy means plenty of characters that also cover a real part of the picture, so a
  /// street sign in a landscape does not qualify.
  static func isTextHeavy(observations: [(characters: Int, box: CGRect)]) -> Bool {
    let characters = observations.reduce(0) { $0 + $1.characters }
    let area = observations.reduce(0.0) { $0 + Double($1.box.width * $1.box.height) }
    return characters >= 40 && min(area, 1) >= 0.03
  }
}

struct NoteImageFinder: Sendable {
  static let maximumImages = 50_000
  static let maximumOCR = 10_000
  static let largestImageBytes: Int64 = 80 * 1_048_576

  func scan(
    root: URL, now: Date = Date(), isCancelled: @Sendable () -> Bool = { false },
    recognize: @Sendable (URL) -> (text: String, heavy: Bool)? = { NoteImageFinder.recognizeText(at: $0) }
  ) -> NoteImageScanResult {
    var images: [NoteImage] = []
    var visited = 0
    var truncated = false
    let keys: [URLResourceKey] = [
      .isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey, .contentModificationDateKey,
    ]
    guard
      let enumerator = FileManager().enumerator(
        at: root, includingPropertiesForKeys: keys,
        options: [.skipsHiddenFiles, .skipsPackageDescendants], errorHandler: { _, _ in true })
    else { return NoteImageScanResult(images: [], visited: 0, ocrCount: 0, truncated: false) }

    var ocrCandidates: [Int] = []
    for case let url as URL in enumerator {
      if isCancelled() { truncated = true; break }
      guard NoteImageRules.imageExtensions.contains(url.pathExtension.lowercased()),
        !PhotoTrashService.isInsideTrash(url),
        let values = try? url.resourceValues(forKeys: Set(keys)),
        values.isRegularFile == true, values.isSymbolicLink != true,
        !ScanFolder.isOnlineOnly(url)
      else { continue }
      visited += 1
      if images.count >= Self.maximumImages { truncated = true; break }
      let bytes = Int64(values.fileSize ?? 0)
      var kinds: Set<NoteImageKind> = []
      var isPhoto = false
      if bytes == 0 {
        kinds.insert(.damaged)
      } else if let source = CGImageSourceCreateWithURL(url as CFURL, nil),
        CGImageSourceGetCount(source) > 0
      {
        if CGImageSourceGetStatus(source) != .statusComplete
          || CGImageSourceGetStatusAtIndex(source, 0) != .statusComplete
        {
          kinds.insert(.damaged)
        }
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        isPhoto = NoteImageRules.isCameraPhoto(properties: properties)
      } else {
        kinds.insert(.damaged)
      }
      if NoteImageRules.isScreenshotName(url.lastPathComponent) || isScreenCapture(url) {
        kinds.insert(.screenshot)
      }
      images.append(
        NoteImage(url: url, bytes: bytes, modifiedAt: values.contentModificationDate, kinds: kinds))
      if !kinds.contains(.damaged), !isPhoto, bytes <= Self.largestImageBytes {
        ocrCandidates.append(images.count - 1)
      }
    }

    markDuplicates(&images, isCancelled: isCancelled)

    // Accurate recognition is serialised inside macOS (about 0.23 s per image with 1 to 6 workers),
    // so a second worker only overlaps file decoding; more would just hold extra images in memory.
    var targets = ocrCandidates
    if targets.count > Self.maximumOCR { targets = Array(targets.prefix(Self.maximumOCR)); truncated = true }
    let urls = targets.map { images[$0].url }
    let outputs = OCRResults(count: urls.count)
    let workers = 2
    DispatchQueue.concurrentPerform(iterations: workers) { worker in
      var position = worker
      while position < urls.count {
        if isCancelled() { return }
        if let output = recognize(urls[position]) {
          outputs.set(position, output)
        } else {
          outputs.recordFailure()
        }
        position += workers
      }
    }
    if isCancelled() { truncated = true }
    var ocrCount = 0
    for (position, index) in targets.enumerated() {
      guard let result = outputs.get(position) else { continue }
      ocrCount += 1
      images[index].text = result.text
      if result.heavy { images[index].kinds.insert(.textPhoto) }
    }
    images = images.filter { !$0.kinds.isEmpty }
    images.sort { ($0.modifiedAt ?? .distantPast) > ($1.modifiedAt ?? .distantPast) }
    return NoteImageScanResult(
      images: images, visited: visited, ocrCount: ocrCount, truncated: truncated,
      unreadable: outputs.failures)
  }

  private func isScreenCapture(_ url: URL) -> Bool {
    guard let item = MDItemCreateWithURL(nil, url as CFURL),
      let value = MDItemCopyAttribute(item, "kMDItemIsScreenCapture" as CFString)
    else { return false }
    return (value as? NSNumber)?.boolValue == true
  }

  /// Exact copies only (same size, then same SHA-256). The oldest file with the shortest name
  /// is treated as the original, so the others are the ones offered for removal.
  private func markDuplicates(_ images: inout [NoteImage], isCancelled: @Sendable () -> Bool) {
    var bySize: [Int64: [Int]] = [:]
    for (index, image) in images.enumerated() where image.bytes > 0 && !image.kinds.contains(.damaged) {
      bySize[image.bytes, default: []].append(index)
    }
    for (_, indexes) in bySize where indexes.count > 1 {
      if isCancelled() { return }
      var byHash: [String: [Int]] = [:]
      for index in indexes {
        if let hash = Self.sha256(images[index].url) { byHash[hash, default: []].append(index) }
      }
      for (_, group) in byHash where group.count > 1 {
        let ordered = group.sorted {
          let a = images[$0], b = images[$1]
          if a.url.lastPathComponent.count != b.url.lastPathComponent.count {
            return a.url.lastPathComponent.count < b.url.lastPathComponent.count
          }
          return (a.modifiedAt ?? .distantFuture) < (b.modifiedAt ?? .distantFuture)
        }
        let original = images[ordered[0]]
        for index in ordered.dropFirst() {
          images[index].kinds.insert(.duplicate)
          images[index].duplicateOf = original.url.lastPathComponent
        }
      }
    }
  }

  private static func sha256(_ url: URL) -> String? {
    guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
    defer { try? handle.close() }
    var hasher = SHA256()
    while let chunk = try? handle.read(upToCount: 1 << 20), !chunk.isEmpty { hasher.update(data: chunk) }
    return hasher.finalize().map { String(format: "%02x", $0) }.joined()
  }

  private static let preferredLanguages = ["ja-JP", "vi-VT", "zh-Hans", "en-US"]

  /// Nil means macOS could not run text recognition, which is not the same as finding no text.
  /// Such a failure lasts until the app is reopened, so retrying here does not help.
  static func recognizeText(at url: URL) -> (text: String, heavy: Bool)? {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
      let image = CGImageSourceCreateThumbnailAtIndex(
        source, 0,
        [
          kCGImageSourceCreateThumbnailFromImageAlways: true,
          kCGImageSourceCreateThumbnailWithTransform: true,
          kCGImageSourceThumbnailMaxPixelSize: 1_280,
        ] as CFDictionary)
    else { return ("", false) }
    let request = VNRecognizeTextRequest()
    // The fast mode only reads Latin letters: it drops Vietnamese accents and finds nothing in
    // Japanese or Chinese. Unsupported languages make the request fail, so they are filtered out.
    request.recognitionLevel = .accurate
    request.automaticallyDetectsLanguage = true
    let supported = Set((try? request.supportedRecognitionLanguages()) ?? [])
    request.recognitionLanguages = preferredLanguages.filter(supported.contains)
    guard (try? VNImageRequestHandler(cgImage: image).perform([request])) != nil,
      let results = request.results
    else { return nil }
    var observations: [(characters: Int, box: CGRect)] = []
    var lines: [String] = []
    for observation in results {
      guard let candidate = observation.topCandidates(1).first else { continue }
      observations.append((NoteImageRules.weightedLength(candidate.string), observation.boundingBox))
      lines.append(candidate.string)
    }
    return (String(lines.joined(separator: "\n").prefix(2_000)), NoteImageRules.isTextHeavy(observations: observations))
  }

  /// Moves chosen images to the Trash (restorable); paths must stay inside `root`.
  func moveToTrash(images: [NoteImage], within root: URL) -> TrashResult {
    LargeFileFinder().moveToTrash(
      files: images.map { LargeFile(url: $0.url, bytes: $0.bytes, modifiedAt: $0.modifiedAt, lastOpenedAt: nil) },
      within: root)
  }
}

/// Slots written from several threads, each by exactly one worker.
private final class OCRResults: @unchecked Sendable {
  private let lock = NSLock()
  private var values: [(text: String, heavy: Bool)?]
  private var failed = 0
  var failures: Int { lock.lock(); defer { lock.unlock() }; return failed }
  func recordFailure() { lock.lock(); failed += 1; lock.unlock() }
  init(count: Int) { values = Array(repeating: nil, count: count) }
  func set(_ index: Int, _ value: (text: String, heavy: Bool)) { lock.lock(); values[index] = value; lock.unlock() }
  func get(_ index: Int) -> (text: String, heavy: Bool)? { lock.lock(); defer { lock.unlock() }; return values[index] }
}

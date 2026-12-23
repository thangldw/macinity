import AppKit
import Foundation
import ImageIO
import UniformTypeIdentifiers
import XCTest

@testable import MacinityStorage

final class NoteImagesTests: XCTestCase {
  func testScreenshotNames() {
    for name in ["Screenshot 2026-01-01 at 10.00.00.png", "Screen Shot 2020.png", "Ảnh chụp màn hình 2026.png",
      "スクリーンショット 2026.png", "屏幕截图 2026.png", "CleanShot 2026.png"] {
      XCTAssertTrue(NoteImageRules.isScreenshotName(name), name)
    }
    XCTAssertFalse(NoteImageRules.isScreenshotName("IMG_1234.jpg"))
    XCTAssertFalse(NoteImageRules.isScreenshotName("holiday screenshot.png"))
  }

  func testTextDensityNeedsBothCharactersAndCoverage() {
    XCTAssertTrue(NoteImageRules.isTextHeavy(observations: [(60, CGRect(x: 0, y: 0, width: 0.8, height: 0.2))]))
    XCTAssertFalse(NoteImageRules.isTextHeavy(observations: [(5, CGRect(x: 0, y: 0, width: 0.3, height: 0.05))]))
    // Lots of characters but a tiny area (a distant sign): not a note.
    XCTAssertFalse(NoteImageRules.isTextHeavy(observations: [(80, CGRect(x: 0, y: 0, width: 0.1, height: 0.02))]))
    XCTAssertFalse(NoteImageRules.isTextHeavy(observations: []))
  }

  func testCameraPhotoNeedsCameraMetadata() {
    XCTAssertTrue(NoteImageRules.isCameraPhoto(properties: [kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFMake: "Apple"]]))
    XCTAssertFalse(NoteImageRules.isCameraPhoto(properties: [kCGImagePropertyTIFFDictionary: [:]]))
    XCTAssertFalse(NoteImageRules.isCameraPhoto(properties: nil))
  }

  private func writePNG(_ url: URL, text: String? = nil, size: Int = 600) throws {
    let context = CGContext(
      data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: size, height: size))
    if let text {
      NSGraphicsContext.saveGraphicsState()
      NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
      (text as NSString).draw(
        in: CGRect(x: 20, y: 20, width: size - 40, height: size - 40),
        withAttributes: [.font: NSFont.systemFont(ofSize: 34), .foregroundColor: NSColor.black])
      NSGraphicsContext.restoreGraphicsState()
    }
    let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, context.makeImage()!, nil)
    XCTAssertTrue(CGImageDestinationFinalize(destination))
  }

  private func tempRoot() throws -> URL {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("notes-\(UUID())")
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    return root
  }

  func testScanFlagsScreenshotsDuplicatesAndDamagedFiles() throws {
    let root = try tempRoot()
    defer { try? FileManager.default.removeItem(at: root) }
    try writePNG(root.appendingPathComponent("Screenshot 2026-01-01 at 10.00.00.png"))
    try writePNG(root.appendingPathComponent("plain.png"), size: 300)
    try FileManager.default.copyItem(
      at: root.appendingPathComponent("plain.png"), to: root.appendingPathComponent("plain copy.png"))
    try Data("not an image".utf8).write(to: root.appendingPathComponent("broken.png"))
    try Data().write(to: root.appendingPathComponent("empty.jpg"))
    try Data("hello".utf8).write(to: root.appendingPathComponent("notes.txt"))
    let result = NoteImageFinder().scan(root: root)
    let byName = Dictionary(uniqueKeysWithValues: result.images.map { ($0.url.lastPathComponent, $0) })
    XCTAssertTrue(byName["Screenshot 2026-01-01 at 10.00.00.png"]?.kinds.contains(.screenshot) == true)
    XCTAssertTrue(byName["broken.png"]?.kinds.contains(.damaged) == true)
    XCTAssertTrue(byName["empty.jpg"]?.kinds.contains(.damaged) == true)
    // The shorter name is kept as the original; only the longer-named copy is flagged.
    XCTAssertTrue(byName["plain copy.png"]?.kinds.contains(.duplicate) == true)
    XCTAssertEqual(byName["plain copy.png"]?.duplicateOf, "plain.png")
    XCTAssertNil(byName["plain.png"])
    XCTAssertNil(byName["notes.txt"])
  }

  func testRecognitionFailureIsReportedNotTreatedAsNoText() throws {
    let root = try tempRoot()
    defer { try? FileManager.default.removeItem(at: root) }
    try writePNG(root.appendingPathComponent("a.png"))
    try writePNG(root.appendingPathComponent("b.png"), size: 300)
    XCTAssertEqual(NoteImageFinder().scan(root: root, recognize: { _ in nil }).unreadable, 2)
    let empty = NoteImageFinder().scan(root: root, recognize: { _ in ("", false) })
    XCTAssertEqual(empty.unreadable, 0)
    XCTAssertEqual(empty.ocrCount, 2)
  }

  func testPhotoOfTextIsRecognisedAndSearchable() throws {
    let root = try tempRoot()
    defer { try? FileManager.default.removeItem(at: root) }
    let note = "Meeting notes: buy milk, call the bank about the invoice, send the report to Alice on Friday morning."
    try writePNG(root.appendingPathComponent("memo.png"), text: note)
    try writePNG(root.appendingPathComponent("blank.png"))
    let result = NoteImageFinder().scan(root: root)
    let memo = result.images.first { $0.url.lastPathComponent == "memo.png" }
    XCTAssertTrue(memo?.kinds.contains(.textPhoto) == true, "OCR text: \(memo?.text ?? "none")")
    XCTAssertTrue(memo?.text.lowercased().contains("invoice") == true)
    XCTAssertNil(result.images.first { $0.url.lastPathComponent == "blank.png" })
  }

  func testTrashStaysInsideRoot() throws {
    let base = try tempRoot()
    defer { try? FileManager.default.removeItem(at: base) }
    let root = base.appendingPathComponent("root")
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    let inside = root.appendingPathComponent("a.png"), outside = base.appendingPathComponent("b.png")
    try writePNG(inside, size: 50); try writePNG(outside, size: 50)
    let result = NoteImageFinder().moveToTrash(
      images: [inside, outside].map { NoteImage(url: $0, bytes: 10, modifiedAt: nil, kinds: [.screenshot]) },
      within: root)
    XCTAssertEqual(result.movedCount, 1)
    XCTAssertTrue(FileManager.default.fileExists(atPath: outside.path))
    for move in result.moves { try? FileManager.default.removeItem(atPath: move.trashPath) }
  }

  func testCancelReachesParallelTextRecognition() throws {
    let root = try tempRoot()
    defer { try? FileManager.default.removeItem(at: root) }
    for index in 0..<40 { try writePNG(root.appendingPathComponent("p\(index).png"), text: "page \(index)") }
    let cancellation = ScanCancellation()
    let lock = NSLock()
    nonisolated(unsafe) var checks = 0
    // 40 enumeration checks pass, then cancel as the OCR workers start.
    let result = NoteImageFinder().scan(root: root) {
      lock.withLock { checks += 1; if checks > 45 { cancellation.cancel() } }
      return cancellation.isCancelled
    }
    XCTAssertTrue(result.truncated)
    XCTAssertLessThan(result.ocrCount, 40)
  }

  func testSearchIgnoresAccentsCaseSpacesAndWidth() {
    XCTAssertTrue(NoteImageRules.searchKey("Thanh toán Hóa đơn trướcthứ sáu").contains(NoteImageRules.searchKey("hoa don truoc thu")))
    XCTAssertTrue(NoteImageRules.searchKey("ĐIỆN LỰC").contains(NoteImageRules.searchKey("dien luc")))
    XCTAssertTrue(NoteImageRules.searchKey("合計１２８００円").contains(NoteImageRules.searchKey("12800")))
    // Voiced kana are different letters, not accents.
    XCTAssertEqual(NoteImageRules.searchKey("請求書 を確認"), "請求書を確認")
  }

  func testShortJapaneseMemoCountsAsLongEnough() {
    XCTAssertEqual(NoteImageRules.weightedLength("電気料金ABC"), 11)
  }

  func testJapaneseAndVietnameseNotesAreRead() throws {
    let root = try tempRoot()
    defer { try? FileManager.default.removeItem(at: root) }
    try writePNG(root.appendingPathComponent("ja.png"), text: "会議メモ：金曜日までに電気料金を支払う。請求書を確認すること。")
    try writePNG(root.appendingPathComponent("vi.png"), text: "Ghi chú: nhớ thanh toán hóa đơn tiền điện trước thứ sáu và gọi ngân hàng.")
    let images = NoteImageFinder().scan(root: root).images
    let japanese = try XCTUnwrap(images.first { $0.url.lastPathComponent == "ja.png" })
    let vietnamese = try XCTUnwrap(images.first { $0.url.lastPathComponent == "vi.png" })
    XCTAssertTrue(japanese.kinds.contains(.textPhoto))
    XCTAssertTrue(japanese.text.contains("請求書"), japanese.text)
    XCTAssertTrue(vietnamese.text.contains("hóa đơn"), vietnamese.text)
    XCTAssertTrue(vietnamese.searchKey.contains(NoteImageRules.searchKey("hoa don")))
  }
}

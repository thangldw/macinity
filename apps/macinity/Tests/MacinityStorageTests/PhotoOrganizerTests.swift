import AVFoundation
import Foundation
import XCTest

@testable import MacinityStorage

final class PhotoOrganizerTests: XCTestCase {
  private var calendar: Calendar {
    var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c
  }
  private let root = URL(fileURLWithPath: "/tmp/pics")
  private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
    calendar.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
  }

  func testMonthFromMetadataIsReadAsWrittenAndValidated() {
    XCTAssertEqual(PhotoOrganizer.month(fromMetadata: "2024:05:17 23:59:59", currentYear: 2026), "202405")
    XCTAssertEqual(PhotoOrganizer.month(fromMetadata: "2024-12-01", currentYear: 2026), "202412")
    XCTAssertNil(PhotoOrganizer.month(fromMetadata: "0000:00:00 00:00:00", currentYear: 2026))
    XCTAssertNil(PhotoOrganizer.month(fromMetadata: "2024:13:01", currentYear: 2026))
    XCTAssertNil(PhotoOrganizer.month(fromMetadata: "2099:01:01", currentYear: 2026))
    XCTAssertNil(PhotoOrganizer.month(fromMetadata: "bad", currentYear: 2026))
    XCTAssertNil(PhotoOrganizer.month(fromMetadata: nil, currentYear: 2026))
  }

  func testMonthFolderNames() {
    XCTAssertTrue(PhotoOrganizer.isMonthFolderName("202405"))
    XCTAssertFalse(PhotoOrganizer.isMonthFolderName("202413"))
    XCTAssertFalse(PhotoOrganizer.isMonthFolderName("2024-05"))
  }

  func testTakenModePrefersMetadataThenCreated() {
    let items = [
      OrganizeCandidate(url: root.appendingPathComponent("a.jpg"), metadataDate: "2023:02:03 10:00:00", created: date(2025, 9, 1), modified: nil),
      OrganizeCandidate(url: root.appendingPathComponent("b.jpg"), metadataDate: nil, created: date(2025, 9, 1), modified: nil),
      OrganizeCandidate(url: root.appendingPathComponent("c.jpg"), metadataDate: "0000:00:00", created: nil, modified: date(2020, 1, 5)),
    ]
    let plan = PhotoOrganizer.plan(candidates: items, root: root, mode: .taken, fileExists: { _ in false }, calendar: calendar, now: date(2026, 1, 1))
    let byName = Dictionary(uniqueKeysWithValues: plan.moves.map { ($0.source.lastPathComponent, $0) })
    XCTAssertEqual(byName["a.jpg"]?.month, "202302")
    XCTAssertEqual(byName["a.jpg"]?.dateSource, .metadata)
    XCTAssertEqual(byName["b.jpg"]?.month, "202509")
    XCTAssertEqual(byName["b.jpg"]?.dateSource, .created)
    XCTAssertEqual(byName["c.jpg"]?.month, "202001")
    XCTAssertEqual(byName["c.jpg"]?.dateSource, .modified)
    XCTAssertEqual(byName["a.jpg"]?.destination.path, "/tmp/pics/202302/a.jpg")
  }

  func testCreatedModeIgnoresMetadata() {
    let item = OrganizeCandidate(url: root.appendingPathComponent("a.jpg"), metadataDate: "2023:02:03", created: date(2025, 9, 1), modified: nil)
    let plan = PhotoOrganizer.plan(candidates: [item], root: root, mode: .created, fileExists: { _ in false }, calendar: calendar)
    XCTAssertEqual(plan.moves.first?.month, "202509")
  }

  func testNoDateAtAllIsCountedNotMoved() {
    let item = OrganizeCandidate(url: root.appendingPathComponent("a.jpg"), metadataDate: nil, created: nil, modified: nil)
    let plan = PhotoOrganizer.plan(candidates: [item], root: root, mode: .taken, fileExists: { _ in false })
    XCTAssertTrue(plan.moves.isEmpty)
    XCTAssertEqual(plan.undated, 1)
  }

  func testAlreadyInRightFolderIsSkipped() {
    let item = OrganizeCandidate(url: root.appendingPathComponent("202302/a.jpg"), metadataDate: "2023:02:03", created: nil, modified: nil)
    let plan = PhotoOrganizer.plan(candidates: [item], root: root, mode: .taken, fileExists: { _ in false }, calendar: calendar, now: date(2026, 1, 1))
    XCTAssertTrue(plan.moves.isEmpty)
    XCTAssertEqual(plan.alreadyOrganized, 1)
  }

  func testNameCollisionsGetSuffixesNeverOverwrite() {
    let a = OrganizeCandidate(url: root.appendingPathComponent("x/IMG.jpg"), metadataDate: "2023:02:03", created: nil, modified: nil)
    let b = OrganizeCandidate(url: root.appendingPathComponent("y/IMG.jpg"), metadataDate: "2023:02:20", created: nil, modified: nil)
    let existing: Set<String> = ["/tmp/pics/202302/IMG.jpg"]
    let plan = PhotoOrganizer.plan(candidates: [a, b], root: root, mode: .taken, fileExists: { existing.contains($0.path) }, calendar: calendar, now: date(2026, 1, 1))
    XCTAssertEqual(Set(plan.moves.map { $0.destination.lastPathComponent }), ["IMG (2).jpg", "IMG (3).jpg"])
  }

  func testApplyThenUndoRestoresEverything() throws {
    let base = FileManager.default.temporaryDirectory.appendingPathComponent("org-\(UUID())")
    let pics = base.appendingPathComponent("pics"), journals = base.appendingPathComponent("j")
    try FileManager.default.createDirectory(at: pics, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: base) }
    try Data("1".utf8).write(to: pics.appendingPathComponent("a.jpg"))
    try Data("2".utf8).write(to: pics.appendingPathComponent("b.jpg"))
    let items = ["a.jpg": "2024:05:01 10:00:00", "b.jpg": "2024:06:01 10:00:00"].map {
      OrganizeCandidate(url: pics.appendingPathComponent($0.key), metadataDate: $0.value, created: nil, modified: nil)
    }
    let plan = PhotoOrganizer.plan(candidates: items, root: pics, mode: .taken, fileExists: { FileManager.default.fileExists(atPath: $0.path) })
    let result = PhotoOrganizer.apply(plan: plan, root: pics, journalDirectory: journals)
    XCTAssertEqual(result.moved, 2, result.errors.joined(separator: ";"))
    XCTAssertTrue(FileManager.default.fileExists(atPath: pics.appendingPathComponent("202405/a.jpg").path))
    XCTAssertTrue(FileManager.default.fileExists(atPath: pics.appendingPathComponent("202406/b.jpg").path))
    let journal = try XCTUnwrap(PhotoOrganizer.latestJournal(in: journals))
    let undone = PhotoOrganizer.undo(journal, journalDirectory: journals)
    XCTAssertEqual(undone.restored, 2)
    XCTAssertTrue(FileManager.default.fileExists(atPath: pics.appendingPathComponent("a.jpg").path))
    XCTAssertFalse(FileManager.default.fileExists(atPath: pics.appendingPathComponent("202405").path), "empty month folder removed")
    XCTAssertNil(PhotoOrganizer.latestJournal(in: journals))
  }

  func testApplyNeverOverwritesAndKeepsUserFilesInMonthFolder() throws {
    let base = FileManager.default.temporaryDirectory.appendingPathComponent("org-\(UUID())")
    let pics = base.appendingPathComponent("pics")
    try FileManager.default.createDirectory(at: pics.appendingPathComponent("202405"), withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: base) }
    try Data("old".utf8).write(to: pics.appendingPathComponent("202405/a.jpg"))
    try Data("new".utf8).write(to: pics.appendingPathComponent("a.jpg"))
    let item = OrganizeCandidate(url: pics.appendingPathComponent("a.jpg"), metadataDate: "2024:05:01", created: nil, modified: nil)
    // Plan computed before another file appears at the destination: apply must refuse to overwrite.
    let stale = PhotoOrganizer.plan(candidates: [item], root: pics, mode: .taken, fileExists: { _ in false })
    let result = PhotoOrganizer.apply(plan: stale, root: pics, journalDirectory: base.appendingPathComponent("j"))
    XCTAssertEqual(result.moved, 0)
    XCTAssertEqual(try String(contentsOf: pics.appendingPathComponent("202405/a.jpg")), "old")
    XCTAssertEqual(try String(contentsOf: pics.appendingPathComponent("a.jpg")), "new")
  }

  func testCandidatesSkipSubfoldersUnlessAsked() throws {
    let base = FileManager.default.temporaryDirectory.appendingPathComponent("org-\(UUID())")
    try FileManager.default.createDirectory(at: base.appendingPathComponent("sub"), withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: base) }
    try Data("x".utf8).write(to: base.appendingPathComponent("top.jpg"))
    try Data("x".utf8).write(to: base.appendingPathComponent("sub/deep.jpg"))
    try Data("x".utf8).write(to: base.appendingPathComponent("doc.txt"))
    XCTAssertEqual(PhotoOrganizer.candidates(in: base, includeSubfolders: false).map { $0.url.lastPathComponent }, ["top.jpg"])
    XCTAssertEqual(Set(PhotoOrganizer.candidates(in: base, includeSubfolders: true).map { $0.url.lastPathComponent }), ["top.jpg", "deep.jpg"])
  }

  func testVideoDateTextKeepsCameraLocalTimeAndConvertsUTC() {
    var tokyo = Calendar(identifier: .gregorian)
    tokyo.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    XCTAssertEqual(
      PhotoOrganizer.videoDateText(string: "2024-05-31T23:30:00+0700", date: nil, calendar: tokyo),
      "2024-05-31T23:30:00+0700")
    XCTAssertEqual(
      PhotoOrganizer.videoDateText(string: "2024-05-31T23:30:00Z", date: nil, calendar: tokyo), "2024-06-01")
    XCTAssertNil(PhotoOrganizer.videoDateText(string: nil, date: nil))
  }

  func testRealMovieRecordingDateIsRead() async throws {
    let base = FileManager.default.temporaryDirectory.appendingPathComponent("org-\(UUID())")
    try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: base) }
    let url = base.appendingPathComponent("clip.mov")
    let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
    let item = AVMutableMetadataItem()
    item.identifier = .quickTimeMetadataCreationDate
    item.dataType = kCMMetadataBaseDataType_UTF8 as String
    item.value = "2021-03-15T10:00:00+0900" as NSString
    writer.metadata = [item]
    let input = AVAssetWriterInput(
      mediaType: .video,
      outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 64, AVVideoHeightKey: 64])
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: nil)
    writer.add(input)
    XCTAssertTrue(writer.startWriting())
    writer.startSession(atSourceTime: .zero)
    var buffer: CVPixelBuffer?
    CVPixelBufferCreate(nil, 64, 64, kCVPixelFormatType_32BGRA, nil, &buffer)
    XCTAssertTrue(adaptor.append(try XCTUnwrap(buffer), withPresentationTime: .zero))
    input.markAsFinished()
    await writer.finishWriting()
    XCTAssertEqual(writer.status, .completed)

    let list = await PhotoOrganizer.addingVideoDates(
      PhotoOrganizer.candidates(in: base, includeSubfolders: false))
    let plan = PhotoOrganizer.plan(candidates: list, root: base, mode: .taken, fileExists: { _ in false })
    XCTAssertEqual(plan.moves.first?.month, "202103")
    XCTAssertEqual(plan.moves.first?.dateSource, .metadata)
  }

  func testNothingMovesWhenUndoRecordCannotBeSaved() throws {
    let base = FileManager.default.temporaryDirectory.appendingPathComponent("org-\(UUID())")
    try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: base) }
    let photo = base.appendingPathComponent("a.jpg"), blocker = base.appendingPathComponent("blocker")
    try Data("1".utf8).write(to: photo)
    try Data().write(to: blocker)  // a file where the journal folder should be
    let item = OrganizeCandidate(url: photo, metadataDate: "2024:05:01", created: nil, modified: nil)
    let plan = PhotoOrganizer.plan(candidates: [item], root: base, mode: .taken, fileExists: { _ in false })
    let result = PhotoOrganizer.apply(plan: plan, root: base, journalDirectory: blocker)
    XCTAssertEqual(result.moved, 0)
    XCTAssertFalse(result.errors.isEmpty)
    XCTAssertTrue(FileManager.default.fileExists(atPath: photo.path))
  }

  func testUndoRecordExistsWhileMovesAreStillRunning() throws {
    let base = FileManager.default.temporaryDirectory.appendingPathComponent("org-\(UUID())")
    let pics = base.appendingPathComponent("pics"), journals = base.appendingPathComponent("j")
    try FileManager.default.createDirectory(at: pics, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: base) }
    let items = try ["a.jpg", "b.jpg"].map { name -> OrganizeCandidate in
      let url = pics.appendingPathComponent(name)
      try Data("1".utf8).write(to: url)
      return OrganizeCandidate(url: url, metadataDate: "2024:05:01", created: nil, modified: nil)
    }
    let plan = PhotoOrganizer.plan(candidates: items, root: pics, mode: .taken, fileExists: { _ in false })
    let calls = Counter()
    let midway = Box()
    // On the second check one file has moved; capture the record a crash here would leave behind.
    let result = PhotoOrganizer.apply(plan: plan, root: pics, journalDirectory: journals) {
      guard calls.next() == 2 else { return false }
      midway.journal = PhotoOrganizer.latestJournal(in: journals)
      return true
    }
    XCTAssertEqual(result.moved, 1)
    let undone = PhotoOrganizer.undo(try XCTUnwrap(midway.journal), journalDirectory: journals)
    XCTAssertEqual(undone.restored, 1)
    XCTAssertEqual(Set(try FileManager.default.contentsOfDirectory(atPath: pics.path)), ["a.jpg", "b.jpg"])
  }
}

private final class Counter: @unchecked Sendable {
  private var value = 0
  func next() -> Int { value += 1; return value }
}
private final class Box: @unchecked Sendable { var journal: OrganizeJournal? }

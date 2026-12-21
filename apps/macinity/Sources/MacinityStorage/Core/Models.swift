import Foundation

enum CleanupConfidence: String, Codable, CaseIterable, Comparable, Sendable {
  case safe
  case review
  case dangerous

  static func < (lhs: CleanupConfidence, rhs: CleanupConfidence) -> Bool {
    lhs.rank < rhs.rank
  }

  var rank: Int {
    switch self {
    case .safe: 0
    case .review: 1
    case .dangerous: 2
    }
  }

  var title: String {
    switch self {
    case .safe: "An toàn"
    case .review: "Cần xem lại"
    case .dangerous: "Nguy hiểm"
    }
  }

  var symbol: String {
    switch self {
    case .safe: "checkmark.shield"
    case .review: "exclamationmark.triangle"
    case .dangerous: "hand.raised"
    }
  }
}

struct TrashMoveRecord: Codable, Identifiable, Hashable, Sendable {
  let id: UUID
  let originalPath: String
  let trashPath: String
  let bytes: Int64
  var restoredAt: Date?

  init(
    id: UUID = UUID(), originalPath: String, trashPath: String, bytes: Int64,
    restoredAt: Date? = nil
  ) {
    self.id = id
    self.originalPath = originalPath
    self.trashPath = trashPath
    self.bytes = bytes
    self.restoredAt = restoredAt
  }
}

struct CleaningTarget: Identifiable, Hashable, Sendable {
  let id: String
  let name: String
  let detail: String
  let relativePath: String
  let symbol: String
  let isSelectedByDefault: Bool
  var confidence: CleanupConfidence = .safe
  var confidenceReason: String = "Dữ liệu có thể tạo lại và được chuyển vào Trash."

  static let defaults: [CleaningTarget] = [
    .init(
      id: "user-caches", name: "Bộ nhớ đệm", detail: "Dữ liệu tạm của các ứng dụng",
      relativePath: "Library/Caches", symbol: "shippingbox", isSelectedByDefault: true),
    .init(
      id: "user-logs", name: "Nhật ký ứng dụng", detail: "Các tệp log trong tài khoản người dùng",
      relativePath: "Library/Logs", symbol: "doc.text", isSelectedByDefault: true),
    .init(
      id: "trash", name: "Thùng rác", detail: "Tệp đã chuyển vào Thùng rác", relativePath: ".Trash",
      symbol: "trash", isSelectedByDefault: false, confidence: .dangerous,
      confidenceReason: "Dọn chính Trash là thao tác vĩnh viễn và không thể hoàn tác."),
    .init(
      id: "xcode-derived-data", name: "Xcode Derived Data",
      detail: "Sản phẩm build và chỉ mục có thể tạo lại",
      relativePath: "Library/Developer/Xcode/DerivedData", symbol: "hammer",
      isSelectedByDefault: true),
    .init(
      id: "xcode-archives", name: "Xcode Archives",
      detail: "Bản lưu trữ ứng dụng; nên kiểm tra trước khi xóa",
      relativePath: "Library/Developer/Xcode/Archives", symbol: "archivebox",
      isSelectedByDefault: false, confidence: .review,
      confidenceReason: "Archive có thể cần để symbolicate crash hoặc phát hành lại ứng dụng."),
    .init(
      id: "npm-cache", name: "NPM Cache", detail: "Bộ nhớ đệm gói npm",
      relativePath: ".npm/_cacache", symbol: "cube.box", isSelectedByDefault: true),
    .init(
      id: "yarn-cache", name: "Yarn Cache", detail: "Bộ nhớ đệm gói Yarn",
      relativePath: "Library/Caches/Yarn", symbol: "cube.box", isSelectedByDefault: true),
    .init(
      id: "pip-cache", name: "Pip Cache", detail: "Bộ nhớ đệm gói Python",
      relativePath: "Library/Caches/pip", symbol: "chevron.left.forwardslash.chevron.right",
      isSelectedByDefault: true),
    .init(
      id: "uv-cache", name: "uv Cache", detail: "Bộ nhớ đệm gói Python của uv",
      relativePath: ".cache/uv", symbol: "chevron.left.forwardslash.chevron.right",
      isSelectedByDefault: true),
    .init(
      id: "puppeteer-cache", name: "Puppeteer Browsers", detail: "Chromium do Puppeteer tải về",
      relativePath: ".cache/puppeteer", symbol: "globe", isSelectedByDefault: true),
    .init(
      id: "cargo-registry", name: "Cargo Registry", detail: "Crate đã tải về và mã nguồn đã giải nén",
      relativePath: ".cargo/registry", symbol: "shippingbox", isSelectedByDefault: true),
    .init(
      id: "huggingface-cache", name: "Hugging Face Models",
      detail: "Model và dataset đã tải về; có thể rất lớn",
      relativePath: ".cache/huggingface", symbol: "brain", isSelectedByDefault: false,
      confidence: .review,
      confidenceReason: "Có thể tải lại, nhưng model lớn sẽ mất thời gian và băng thông."),
    .init(
      id: "ollama-models", name: "Ollama Models",
      detail: "Model ngôn ngữ chạy cục bộ; thường vài GB mỗi model",
      relativePath: ".ollama/models", symbol: "brain", isSelectedByDefault: false,
      confidence: .review,
      confidenceReason: "Tải lại được bằng ollama pull, nhưng mất thời gian và băng thông."),
    .init(
      id: "lmstudio-models", name: "LM Studio Models",
      detail: "Model đã tải về trong LM Studio; có thể rất lớn",
      relativePath: ".lmstudio/models", symbol: "brain", isSelectedByDefault: false,
      confidence: .review,
      confidenceReason: "Tải lại được, nhưng model lớn mất thời gian và băng thông."),
    .init(
      id: "gradle-caches", name: "Gradle Caches", detail: "Thư viện và bản build đã tải về",
      relativePath: ".gradle/caches", symbol: "hammer", isSelectedByDefault: false,
      confidence: .review,
      confidenceReason: "Tạo lại được, nhưng lần build kế tiếp sẽ tải lại và chậm hơn."),
    .init(
      id: "go-mod-cache", name: "Go Module Cache", detail: "Module Go đã tải về",
      relativePath: "go/pkg/mod/cache", symbol: "shippingbox", isSelectedByDefault: true),
    .init(
      id: "pnpm-store", name: "pnpm Store", detail: "Kho gói dùng chung của pnpm",
      relativePath: "Library/pnpm/store", symbol: "cube.box", isSelectedByDefault: false,
      confidence: .review,
      confidenceReason: "Dự án hiện có vẫn chạy được, nhưng lần cài kế tiếp phải tải lại gói."),
    .init(
      id: "bun-cache", name: "Bun Cache", detail: "Bộ nhớ đệm gói của Bun",
      relativePath: ".bun/install/cache", symbol: "cube.box", isSelectedByDefault: true),
  ]
}

extension CleaningTarget {
  /// Drops targets whose folder lives inside another target in the list, so sizes of nested
  /// folders (for example `Library/Caches/pip` inside `Library/Caches`) are not counted twice.
  static func withoutNested(_ targets: [CleaningTarget]) -> [CleaningTarget] {
    targets.filter { candidate in
      !targets.contains { other in
        other.id != candidate.id && candidate.relativePath.hasPrefix(other.relativePath + "/")
      }
    }
  }
}

struct ScanResult: Identifiable, Sendable {
  let target: CleaningTarget
  let bytes: Int64
  let issue: String?

  var id: String { target.id }
}

struct CleanupResult: Sendable {
  let target: CleaningTarget
  let affectedBytes: Int64
  let removedItems: Int
  let errors: [String]
  let recoverable: Bool
  let moves: [TrashMoveRecord]
}

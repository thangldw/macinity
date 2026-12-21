import Foundation

/// A container VM disk (Colima, Docker Desktop). These are never moved to the Trash: deleting a
/// VM disk takes every container, image and volume with it and can corrupt a running VM.
struct DevVMFinding: Sendable, Equatable, Identifiable {
  var id: String { name }
  let name: String
  let url: URL
  let bytes: Int64
  /// A command the user can run themselves to reclaim space from inside the VM.
  let command: String
  let note: String
}

struct DevVMDetector: Sendable {
  let homeURL: URL

  init(homeURL: URL = FileManager.default.homeDirectoryForCurrentUser) {
    self.homeURL = homeURL.standardizedFileURL
  }

  struct Candidate: Sendable {
    let name: String
    let relativePath: String
    let command: String
    let note: String
  }

  static let candidates: [Candidate] = [
    Candidate(
      name: "Colima", relativePath: ".colima",
      command: "docker system prune -a --volumes",
      note:
        "Lệnh dọn image, container và volume không còn dùng bên trong máy ảo. Đĩa ảo có thể không tự co lại sau đó. Xóa hẳn máy ảo (colima delete) sẽ mất toàn bộ container và volume."
    ),
    Candidate(
      name: "Docker Desktop", relativePath: "Library/Containers/com.docker.docker/Data",
      command: "docker system prune -a --volumes",
      note:
        "Lệnh dọn image, container và volume không còn dùng. Có thể giảm thêm kích thước đĩa ảo trong Docker Desktop > Settings > Resources."
    ),
  ]

  /// Only VM data that is really on disk counts (sparse disk images occupy fewer blocks).
  func scan(minimumBytes: Int64 = guardianGibibyte) -> [DevVMFinding] {
    let walker = CloudMirrorDetector(homeURL: homeURL)
    return Self.candidates.compactMap { candidate in
      let url = homeURL.appendingPathComponent(candidate.relativePath, isDirectory: true)
      guard FileManager.default.fileExists(atPath: url.path) else { return nil }
      let bytes = walker.materializedBytes(at: url)
      guard bytes >= minimumBytes else { return nil }
      return DevVMFinding(
        name: candidate.name, url: url, bytes: bytes, command: candidate.command,
        note: candidate.note)
    }.sorted { $0.bytes > $1.bytes }
  }
}

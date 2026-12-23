import Foundation
import MacinityCore

/// The folder a file tool works on: one of the usual home folders or any folder the user picks.
struct ScanFolder: Hashable, Identifiable, Sendable {
  let url: URL
  var id: String { url.path }
  var name: String {
    url.path == "/" ? FileManager.default.displayName(atPath: "/") : url.lastPathComponent
  }

  init(_ url: URL) { self.url = URL(fileURLWithPath: url.standardizedFileURL.path, isDirectory: true) }

  private static func home(_ name: String) -> ScanFolder {
    ScanFolder(FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(name))
  }
  static let pictures = home("Pictures")
  static let desktop = home("Desktop")
  static let downloads = home("Downloads")
  static let documents = home("Documents")
  static let movies = home("Movies")

  static let homeFolder = ScanFolder(FileManager.default.homeDirectoryForCurrentUser)
  static let startupDisk = ScanFolder(URL(fileURLWithPath: "/"))

  static let imagePresets = [pictures, desktop, downloads, documents]
  static let filePresets = [downloads, documents, desktop, movies]

  static let duplicatePresets = [homeFolder] + filePresets
  static let measurePresets = [homeFolder, startupDisk] + filePresets

  enum Rejection: Equatable { case system, package, home }

  /// Why a chosen folder cannot be used, or nil. These tools move files, so folders owned by
  /// macOS or by apps are refused whatever the user picks.
  static func rejection(
    for folder: URL, sorting: Bool, home: URL = FileManager.default.homeDirectoryForCurrentUser
  ) -> Rejection? {
    let url = folder.resolvingSymlinksInPath().standardizedFileURL
    let home = home.resolvingSymlinksInPath().standardizedFileURL
    let path = url.path
    func isAt(_ root: String) -> Bool { path == root || path.hasPrefix(root + "/") }

    if ["/", "/Users", "/Volumes"].contains(path) || PhotoTrashService.isInsideTrash(url) { return .system }
    let systemRoots = ["/System", "/Library", "/Applications", "/bin", "/sbin", "/usr", "/etc", "/opt", "/dev", "/cores"]
    if systemRoots.contains(where: isAt) { return .system }
    // Temporary folders are the only part of /private a user has reason to pick.
    if isAt("/private"), !isAt("/private/tmp"), !isAt("/private/var/folders") { return .system }
    if isAt(home.path + "/Library"), !isCloudFolder(url, home: home) { return .system }

    var current = url
    while current.path != "/" {
      if packageExtensions.contains(current.pathExtension.lowercased()) { return .package }
      current.deleteLastPathComponent()
    }
    // Sorting would drop month folders beside Documents, Desktop and so on.
    if sorting, path == home.path { return .home }
    return nil
  }

  private static let packageExtensions: Set<String> = [
    "app", "photoslibrary", "photolibrary", "aplibrary", "musiclibrary", "tvlibrary", "fcpbundle",
    "imovielibrary", "bundle", "framework", "xcodeproj", "backupbundle", "sparsebundle",
  ]

  static func isCloudFolder(
    _ folder: URL, home: URL = FileManager.default.homeDirectoryForCurrentUser
  ) -> Bool {
    let path = folder.resolvingSymlinksInPath().standardizedFileURL.path
    let library = home.resolvingSymlinksInPath().standardizedFileURL.path + "/Library"
    // The containers themselves hold app data; only what is inside them is the user's.
    return path.hasPrefix(library + "/CloudStorage/")
      || path.hasPrefix(library + "/Mobile Documents/")
  }

  /// True for a file whose contents exist only in the cloud. Reading one makes macOS download it.
  static func isOnlineOnly(_ url: URL) -> Bool {
    var info = stat()
    guard lstat(url.path, &info) == 0 else { return false }
    return isOnlineOnly(flags: info.st_flags)
  }
  static func isOnlineOnly(flags: UInt32) -> Bool { flags & 0x4000_0000 != 0 }  // SF_DATALESS
}

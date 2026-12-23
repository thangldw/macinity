import AppKit
import MacinityCore
import SwiftUI

/// The usual folders in a menu, plus a button to pick any other folder.
struct ScanFolderPicker: View {
  @Binding var selection: ScanFolder
  let presets: [ScanFolder]
  var sorting = false
  /// Tools that only measure may look anywhere; tools that move files may not.
  var readOnly = false
  /// Off where the page header already shows the path.
  var showsPath = true
  @State private var problem: String?

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack(spacing: 8) {
        Picker(L10n.text("Folder"), selection: $selection) {
          ForEach(presets) { Text($0.name).tag($0) }
          if !presets.contains(selection) {
            Divider()
            Text(selection.name).tag(selection)
          }
        }.frame(maxWidth: 260, alignment: .leading)
        Button(L10n.text("Choose other folder…")) { choose() }
      }
      if showsPath {
        Text(selection.url.path).font(.caption).foregroundStyle(.secondary)
          .lineLimit(1).truncationMode(.middle).textSelection(.enabled)
      }
      if !readOnly, ScanFolder.isCloudFolder(selection.url) {
        Text(L10n.text("This folder syncs with the cloud, so changes here also reach your other devices."))
          .font(.caption).foregroundStyle(MacinityTheme.caution)
      }
      if let problem { Text(problem).font(.caption).foregroundStyle(.red) }
    }
    .onChange(of: selection) { _ in problem = nil }
  }

  private func choose() {
    let panel = NSOpenPanel()
    panel.canChooseDirectories = true
    panel.canChooseFiles = false
    panel.allowsMultipleSelection = false
    panel.directoryURL = selection.url
    guard panel.runModal() == .OK, let url = panel.url else { return }
    switch readOnly ? nil : ScanFolder.rejection(for: url, sorting: sorting) {
    case .system: problem = L10n.text("This folder belongs to macOS or to apps. Choose one of your own folders.")
    case .package: problem = L10n.text("This is an app or library package. Moving files inside it could damage it.")
    case .home: problem = L10n.text("Choose a folder inside your home folder, not the home folder itself.")
    case nil:
      problem = nil
      selection = ScanFolder(url)
    }
  }
}

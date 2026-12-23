import MacinityCore
import SwiftUI

public struct NoteImagesUtilityView: View {
  @StateObject private var model = NoteImagesViewModel()
  @State private var confirmsTrash = false
  public init() {}

  private func title(_ kind: NoteImageKind) -> String {
    switch kind {
    case .screenshot: L10n.text("Screenshots")
    case .textPhoto: L10n.text("Photos of text")
    case .duplicate: L10n.text("Exact copies")
    case .damaged: L10n.text("Damaged or partial")
    }
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(
        L10n.text(
          "Finds screenshots, photos of text (notes, receipts, whiteboards), exact copies and damaged images. Text is read on this Mac only and kept in memory while you review. Nothing is deleted: chosen files go to the Trash and can be restored."
        )
      ).font(.caption).foregroundStyle(.secondary)
      Text(L10n.text("Files stored only in the cloud are skipped, so nothing is downloaded."))
        .font(.caption).foregroundStyle(.secondary)
      ScanFolderPicker(selection: $model.location, presets: ScanFolder.imagePresets)
        .disabled(model.isTrashing)
      HStack(spacing: 12) {
        Button(L10n.text("Scan")) { model.scan() }.disabled(model.isScanning || model.isTrashing)
        if model.isScanning {
          ProgressView().controlSize(.small)
          Button(L10n.text("Cancel")) { model.cancel() }
          Text(L10n.text("Reading text. The first scan can take about a minute longer while macOS prepares."))
            .font(.caption).foregroundStyle(.secondary)
        }
      }
      if let message = model.summary { Text(message).font(.callout) }
      if let error = model.errorMessage { Text(error).font(.caption).foregroundStyle(.red) }
      if let result = model.result {
        if result.unreadable > 0 {
          Text(
            String(
              format: L10n.text("macOS could not read text in %lld images. Quit and reopen Macinity, then scan again."),
              result.unreadable)
          ).font(.callout).foregroundStyle(MacinityTheme.caution)
        }
        HStack(spacing: 8) {
          chip(nil, L10n.text("All"), result.images.count)
          ForEach(NoteImageKind.allCases) { kind in chip(kind, title(kind), result.count(kind)) }
          Spacer()
          TextField(L10n.text("Search text in images"), text: $model.query)
            .textFieldStyle(.roundedBorder).frame(maxWidth: 220)
        }
        if model.visible.isEmpty {
          Text(L10n.text("No images match.")).foregroundStyle(.secondary)
        } else {
          ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 170), spacing: 12)], spacing: 12) {
              ForEach(model.visible) { image in card(image) }
            }
          }.frame(minHeight: 260)
        }
        Text(
          result.truncated
            ? L10n.text("The list may be incomplete because the scan hit a limit.")
            : String(format: L10n.text("%lld images checked."), result.visited)
        ).font(.caption).foregroundStyle(.secondary)
        HStack {
          Text(String(format: L10n.text("Selected: %@"), ByteCount.string(model.selectedBytes)))
          Spacer()
          Button(L10n.text("Move to Trash")) { confirmsTrash = true }
            .disabled(model.selectedImages.isEmpty || model.isTrashing)
        }
      }
      Spacer(minLength: 0)
    }
    .padding(.top, 8)
    .alert(L10n.text("Move selected files to the Trash?"), isPresented: $confirmsTrash) {
      Button(L10n.text("Move to Trash"), role: .destructive) { model.trashSelected() }
      Button(L10n.text("Cancel"), role: .cancel) {}
    } message: {
      Text(
        String(
          format: L10n.text("%lld files, %@. You can restore them from the Trash."),
          model.selectedImages.count, ByteCount.string(model.selectedBytes)))
    }
  }

  private func chip(_ kind: NoteImageKind?, _ label: String, _ count: Int) -> some View {
    Button("\(label) (\(count))") { model.filter = kind }
      .buttonStyle(.bordered).tint(model.filter == kind ? MacinityTheme.accent : .secondary)
  }

  private func card(_ image: NoteImage) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      ZStack(alignment: .topLeading) {
        PhotoThumbnail(url: image.url, maxPixel: 360).frame(height: 120).cornerRadius(6)
          .onTapGesture(count: 2) { model.open(image.url) }
        Toggle("", isOn: model.binding(for: image)).labelsHidden().padding(6)
      }
      Text(image.url.lastPathComponent).font(.caption.bold()).lineLimit(1).truncationMode(.middle)
      Text(
        image.kinds.sorted { $0.rawValue < $1.rawValue }.map(title).joined(separator: " · ")
      ).font(.caption2).foregroundStyle(MacinityTheme.accent)
      if let original = image.duplicateOf {
        Text(String(format: L10n.text("Same as %@"), original)).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
      }
      if !image.snippet.isEmpty {
        Text(image.snippet).font(.caption2).foregroundStyle(.secondary).lineLimit(2)
      }
      HStack {
        Text(ByteCount.string(image.bytes)).font(.caption2).monospacedDigit()
        Spacer()
        Button(L10n.text("Show in Finder")) { model.reveal(image.url) }.buttonStyle(.borderless).font(.caption2)
      }
    }
    .padding(6)
    .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 8))
  }
}

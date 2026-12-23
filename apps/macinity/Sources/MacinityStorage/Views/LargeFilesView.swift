import MacinityCore
import SwiftUI

public struct LargeFilesUtilityView: View {
  @StateObject private var model = LargeFilesViewModel()
  @State private var confirmsTrash = false
  public init() {}

  public var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(
        L10n.text(
          "Finds big files you have not opened for a while. Nothing is deleted: chosen files go to the Trash and can be restored. Hidden files, app packages and symlinks are skipped."
        )
      ).font(.caption).foregroundStyle(.secondary)
      HStack(spacing: 12) {
        Picker(L10n.text("Folder"), selection: $model.location) {
          ForEach(LargeFilesViewModel.Location.allCases) { Text($0.rawValue).tag($0) }
        }.frame(maxWidth: 220)
        Picker(L10n.text("At least"), selection: $model.minimumMegabytes) {
          Text("50 MB").tag(50); Text("100 MB").tag(100); Text("500 MB").tag(500)
          Text("1 GB").tag(1024)
        }.frame(maxWidth: 190)
        Picker(L10n.text("Not used for"), selection: $model.unusedForDays) {
          Text(L10n.text("Any time")).tag(0)
          Text(L10n.text("30 days")).tag(30); Text(L10n.text("90 days")).tag(90)
          Text(L10n.text("1 year")).tag(365)
        }.frame(maxWidth: 220)
        Button(L10n.text("Scan")) { model.scan() }.disabled(model.isScanning || model.isTrashing)
        if model.isScanning {
          ProgressView().controlSize(.small)
          Button(L10n.text("Cancel")) { model.cancel() }
        }
      }
      if let message = model.summary { Text(message).font(.callout) }
      if let error = model.errorMessage { Text(error).font(.caption).foregroundStyle(.red) }
      if let result = model.result {
        if result.files.isEmpty {
          Text(L10n.text("No files match these filters.")).foregroundStyle(.secondary)
        } else {
          List(result.files) { file in
            HStack(spacing: 10) {
              Toggle("", isOn: model.binding(for: file)).labelsHidden()
              VStack(alignment: .leading, spacing: 2) {
                Text(file.url.lastPathComponent).lineLimit(1)
                Text(file.url.deletingLastPathComponent().path)
                  .font(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
              }
              Spacer()
              VStack(alignment: .trailing, spacing: 2) {
                Text(ByteCount.string(file.bytes)).monospacedDigit()
                if let days = file.daysUnused(now: Date()) {
                  Text(String(format: L10n.text("%lld days unused"), days))
                    .font(.caption).foregroundStyle(.secondary)
                }
              }
              Button(L10n.text("Show in Finder")) { model.reveal(file.url) }
                .buttonStyle(.borderless)
            }
          }.frame(minHeight: 220)
        }
        Text(
          result.truncated
            ? L10n.text("The list may be incomplete because the scan hit a limit.")
            : String(format: L10n.text("%lld files checked."), result.visited)
        ).font(.caption).foregroundStyle(.secondary)
        HStack {
          Text(
            String(
              format: L10n.text("Selected: %@"), ByteCount.string(model.selectedBytes)))
          Spacer()
          Button(L10n.text("Move to Trash")) { confirmsTrash = true }
            .disabled(model.selectedFiles.isEmpty || model.isTrashing)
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
          model.selectedFiles.count, ByteCount.string(model.selectedBytes)))
    }
  }
}

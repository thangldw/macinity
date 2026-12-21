import AppKit
import MacinityCore
import SwiftUI

/// Read-only report that can be copied or saved as Markdown.
struct ReportSheet: View {
  let title: String
  let text: String
  let fileName: String
  let close: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(L10n.text(title)).font(.title3.bold())
      ScrollView {
        Text(text).font(.system(.caption, design: .monospaced)).textSelection(.enabled)
          .frame(maxWidth: .infinity, alignment: .leading)
      }
      .padding(10).background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 8))
      Text(L10n.text("Đường dẫn trong thư mục cá nhân được thay bằng ~ nên có thể chia sẻ."))
        .font(.caption).foregroundStyle(.secondary)
      HStack {
        Button(L10n.text("Sao chép")) {
          NSPasteboard.general.clearContents()
          NSPasteboard.general.setString(text, forType: .string)
        }
        Button(L10n.text("Lưu…")) { save() }
        Spacer()
        Button(L10n.text("Đóng"), action: close).keyboardShortcut(.cancelAction)
      }
    }
    .padding(20).frame(minWidth: 520, minHeight: 360)
  }

  private func save() {
    let panel = NSSavePanel()
    panel.nameFieldStringValue = fileName
    panel.allowedContentTypes = [.plainText]
    guard panel.runModal() == .OK, let url = panel.url else { return }
    try? text.write(to: url, atomically: true, encoding: .utf8)
  }
}

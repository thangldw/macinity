import MacinityCore
import SwiftUI

struct QuickCleanView: View {
  @ObservedObject var model: CleanerViewModel
  @State private var showsConfirmation = false
  @State private var showsErrors = false
  @State private var showsPurgeConfirmation = false

  var body: some View {
    VStack(spacing: 0) {
      PageHeader(
        title: "Dọn nhanh",
        subtitle: "Cache, log và dữ liệu build có thể tạo lại",
        symbol: "sparkles",
        value: ByteCount.string(model.selectedBytes),
        valueLabel: "đang được chọn"
      )
      Divider()
      List {
        Section("Hạng mục") {
          ForEach($model.rows) { $row in
            HStack(spacing: 14) {
              Toggle("", isOn: $row.isSelected).toggleStyle(.checkbox).labelsHidden().disabled(
                model.isWorking)
              Image(systemName: row.target.symbol).frame(width: 24).foregroundStyle(MacinityTheme.info)
              VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 7) {
                  Text(L10n.text(row.target.name)).fontWeight(.medium)
                  Label(
                    L10n.text(row.target.confidence.title),
                    systemImage: row.target.confidence.symbol
                  )
                  .font(.caption2)
                  .foregroundStyle(
                    row.target.confidence == .safe
                      ? MacinityTheme.positive : row.target.confidence == .review ? MacinityTheme.caution : MacinityTheme.critical)
                }
                Text(L10n.text(row.issue ?? row.target.detail))
                  .font(.caption)
                  .foregroundStyle(row.issue == nil ? Color.secondary : MacinityTheme.critical)
                Text(L10n.text(row.target.confidenceReason))
                  .font(.caption2)
                  .foregroundStyle(.secondary)
              }
              Spacer()
              Text(model.hasScanned ? ByteCount.string(row.bytes) : "—").foregroundStyle(.secondary)
                .monospacedDigit()
            }
            .padding(.vertical, 6)
          }
        }
      }
      .listStyle(.inset)
      Divider()
      HStack(spacing: 12) {
        if model.isWorking { ProgressView().controlSize(.small) }
        VStack(alignment: .leading, spacing: 2) {
          Text(L10n.text(model.status)).font(.callout)
          if let summary = model.cleanupSummary {
            Text(L10n.text(summary)).font(.caption).foregroundStyle(MacinityTheme.positive)
          }
        }
        Spacer()
        Button("Quét lại") { model.scan() }.disabled(model.isWorking)
        if !model.pendingTrashMoves.isEmpty {
          Button("Xóa hẳn \(ByteCount.string(model.pendingTrashBytes)) để giải phóng ngay") {
            showsPurgeConfirmation = true
          }
          .disabled(model.isWorking)
        }
        Button("Chạy thử") { model.previewSelected() }
          .help("Xem chính xác những gì sẽ bị dọn mà không thay đổi gì")
          .disabled(model.isWorking || !model.hasScanned || model.selectedCount == 0)
        Button("Dọn dẹp…") { showsConfirmation = true }
          .buttonStyle(.borderedProminent)
          .disabled(
            model.isWorking || !model.hasScanned || model.selectedCount == 0
              || model.selectedBytes == 0)
      }
      .padding(18)
    }
    .sheet(
      isPresented: Binding(
        get: { model.dryRunReport != nil }, set: { if !$0 { model.dryRunReport = nil } })
    ) {
      ReportSheet(
        title: "Chạy thử — chưa có gì bị thay đổi", text: model.dryRunReport ?? "",
        fileName: "macinity-cleanup-preview.md"
      ) { model.dryRunReport = nil }
    }
    .alert("Xác nhận dọn dẹp", isPresented: $showsConfirmation) {
      Button("Hủy", role: .cancel) {}
      Button("Dọn dẹp", role: .destructive) { model.cleanSelected() }
    } message: {
      Text(
        "Chuyển khoảng \(ByteCount.string(model.selectedBytes)) từ \(model.selectedCount) hạng mục vào Trash. Dọn chính Trash sẽ xóa vĩnh viễn nội dung và thực sự giải phóng dung lượng."
      )
    }
    .alert("Xóa hẳn các mục vừa dọn?", isPresented: $showsPurgeConfirmation) {
      Button("Hủy", role: .cancel) {}
      Button("Xóa hẳn", role: .destructive) { model.purgePendingTrash() }
    } message: {
      Text(
        "Xóa vĩnh viễn \(ByteCount.string(model.pendingTrashBytes)) mà Macinity vừa chuyển vào Trash. Các mục khác trong Trash không bị ảnh hưởng. Sau bước này không thể khôi phục."
      )
    }
    .alert("Một số mục không thể xóa", isPresented: $showsErrors) {
      Button("Đóng", role: .cancel) {}
    } message: {
      Text(L10n.text(model.errorDetails ?? ""))
    }
    .onChange(of: model.errorDetails) { showsErrors = $0 != nil }
  }
}

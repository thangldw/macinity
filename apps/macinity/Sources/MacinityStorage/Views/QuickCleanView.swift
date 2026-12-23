import MacinityCore
import SwiftUI

struct QuickCleanView: View {
  @ObservedObject var model: CleanerViewModel
  @State private var showsConfirmation = false
  @State private var showsErrors = false
  @State private var showsPurgeConfirmation = false
  @State private var showsItems = false

  var body: some View {
    ScrollView {
      VStack(spacing: 18) {
        hero
        if let summary = model.cleanupSummary {
          Text(L10n.text(summary)).font(.callout).foregroundStyle(MacinityTheme.positive)
            .multilineTextAlignment(.center)
        }
        DisclosureGroup(isExpanded: $showsItems) {
          VStack(spacing: 0) {
            ForEach($model.rows) { $row in
              itemRow($row)
              Divider()
            }
          }.padding(.top, 8)
        } label: {
          Text(L10n.text("Choose what gets cleaned")).font(.headline)
        }
        .macinitySurface(padding: 16)
      }
      .frame(maxWidth: 760).padding(24).frame(maxWidth: .infinity)
    }
    .onAppear { if !model.hasScanned { model.scan() } }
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

  private var canClean: Bool {
    !model.isWorking && model.hasScanned && model.selectedCount > 0 && model.selectedBytes > 0
  }

  /// One number and one button. Cleaning moves to the Trash, so freeing the space is a second,
  /// separately confirmed step.
  private var hero: some View {
    VStack(spacing: 12) {
      Image(systemName: "sparkles").font(.system(size: 36, weight: .semibold))
        .foregroundStyle(MacinityTheme.accent).accessibilityHidden(true)
      if !model.hasScanned || model.isWorking {
        ProgressView()
        Text(L10n.text(model.status)).font(.title3).foregroundStyle(MacinityTheme.secondary)
      } else if model.selectedBytes > 0 {
        Text(ByteCount.string(model.selectedBytes))
          .font(.system(size: 52, weight: .bold)).monospacedDigit()
        Text(L10n.text("ready to clean from caches, logs and build leftovers"))
          .foregroundStyle(MacinityTheme.secondary).multilineTextAlignment(.center)
      } else {
        Text(L10n.text("Nothing to clean right now")).font(.title.bold())
      }
      Button {
        showsConfirmation = true
      } label: {
        Text(L10n.text("Clean now")).font(.title3.bold())
          .padding(.horizontal, 32).padding(.vertical, 6)
      }
      .buttonStyle(.borderedProminent).controlSize(.large).disabled(!canClean)
      if !model.pendingTrashMoves.isEmpty {
        Button {
          showsPurgeConfirmation = true
        } label: {
          Text(
            String(
              format: L10n.text("Free %@ now"), ByteCount.string(model.pendingTrashBytes)))
        }
        .controlSize(.large).disabled(model.isWorking)
      }
      HStack(spacing: 18) {
        Button(L10n.text("See what will be cleaned")) { model.previewSelected() }
          .disabled(model.isWorking || !model.hasScanned || model.selectedCount == 0)
        Button(L10n.text("Scan again")) { model.scan() }.disabled(model.isWorking)
      }.buttonStyle(.link)
    }
    .frame(maxWidth: .infinity)
    .macinitySurface(padding: 28)
  }

  private func itemRow(_ row: Binding<TargetRow>) -> some View {
    let value = row.wrappedValue
    return HStack(spacing: 14) {
      Toggle("", isOn: row.isSelected).toggleStyle(.checkbox).labelsHidden()
        .disabled(model.isWorking)
      Image(systemName: value.target.symbol).frame(width: 24).foregroundStyle(MacinityTheme.info)
      VStack(alignment: .leading, spacing: 3) {
        HStack(spacing: 7) {
          Text(L10n.text(value.target.name)).fontWeight(.medium)
          Label(
            L10n.text(value.target.confidence.title), systemImage: value.target.confidence.symbol
          )
          .font(.caption2)
          .foregroundStyle(
            value.target.confidence == .safe
              ? MacinityTheme.positive
              : value.target.confidence == .review ? MacinityTheme.caution : MacinityTheme.critical)
        }
        Text(L10n.text(value.issue ?? value.target.detail)).font(.caption)
          .foregroundStyle(value.issue == nil ? Color.secondary : MacinityTheme.critical)
        Text(L10n.text(value.target.confidenceReason)).font(.caption2).foregroundStyle(.secondary)
      }
      Spacer()
      Text(model.hasScanned ? ByteCount.string(value.bytes) : "—")
        .foregroundStyle(.secondary).monospacedDigit()
    }
    .padding(.vertical, 8)
  }
}

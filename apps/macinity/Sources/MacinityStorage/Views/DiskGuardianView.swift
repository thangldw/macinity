import AppKit
import MacinityCore
import SwiftUI

struct DiskGuardianView: View {
  @ObservedObject var model: DiskGuardianViewModel
  let openQuickClean: () -> Void
  @State private var evictCandidate: CloudMirrorFinding?
  @State private var reportText: String?

  var body: some View {
    VStack(spacing: 0) {
      PageHeader(
        title: "Disk Guardian",
        subtitle: "Tìm thứ đang chiếm ổ đĩa và cách lấy lại dung lượng an toàn",
        symbol: "internaldrive",
        value: model.report.map { ByteCount.string($0.freeBytes) } ?? "—",
        valueLabel: "còn trống"
      )
      Divider()
      if let report = model.report {
        List {
          Section { pressureBanner(report) }
          if let message = model.evictionMessage {
            Section { Text(L10n.text(message)).font(.callout) }
          }
          Section("Cách lấy lại dung lượng") {
            if model.recommendations.isEmpty {
              Text(L10n.text("Không tìm thấy mục nào cần xử lý ngay."))
                .foregroundStyle(.secondary)
            }
            ForEach(model.recommendations) { item in recommendationRow(item) }
          }
        }
        .listStyle(.inset)
      } else {
        Spacer()
        if model.isScanning {
          ProgressView(L10n.text("Đang kiểm tra ổ đĩa…"))
        } else {
          Text(L10n.text("Chưa kiểm tra")).foregroundStyle(.secondary)
        }
        Spacer()
      }
      Divider()
      HStack {
        if model.isEvicting { ProgressView().controlSize(.small) }
        if model.isScanning { ProgressView().controlSize(.small) }
        Text(
          L10n.text(
            model.isScanning
              ? "Thư mục cloud lớn có thể mất vài phút để kiểm tra."
              : "Disk Guardian không xóa tệp nào và chỉ hành động khi bạn xác nhận.")
        )
        .font(.caption).foregroundStyle(.secondary)
        Spacer()
        Button(L10n.text("Báo cáo")) {
          if let report = model.report {
            reportText = ReportText.guardianMarkdown(
              report, home: FileManager.default.homeDirectoryForCurrentUser)
          }
        }.disabled(model.report == nil)
        Button(L10n.text("Kiểm tra lại")) { model.scan() }.disabled(model.isScanning)
      }
      .padding(18)
    }
    .onAppear { if model.report == nil { model.scan() } }
    .sheet(
      isPresented: Binding(get: { reportText != nil }, set: { if !$0 { reportText = nil } })
    ) {
      ReportSheet(
        title: "Báo cáo ổ đĩa", text: reportText ?? "", fileName: "macinity-disk-report.md"
      ) { reportText = nil }
    }
    .alert(
      L10n.text("Chuyển iCloud Drive sang chỉ trên iCloud?"),
      isPresented: Binding(
        get: { evictCandidate != nil }, set: { if !$0 { evictCandidate = nil } })
    ) {
      Button(L10n.text("Gỡ bản trên máy")) {
        if let finding = evictCandidate { model.makeICloudOnlineOnly(finding) }
        evictCandidate = nil
      }
      Button(L10n.text("Hủy"), role: .cancel) { evictCandidate = nil }
    } message: {
      Text(
        L10n.text(
          "Đây KHÔNG phải xóa. Tệp vẫn nằm trên iCloud và tải lại khi bạn mở. Chỉ tệp đã tải lên iCloud xong mới được gỡ; tệp chưa đồng bộ được giữ nguyên. Cần mạng để mở lại các tệp này."
        ))
    }
  }

  private func color(for pressure: DiskPressure) -> Color {
    switch pressure {
    case .healthy: MacinityTheme.positive
    case .low: MacinityTheme.caution
    case .critical: MacinityTheme.critical
    }
  }

  private func pressureBanner(_ report: GuardianReport) -> some View {
    let tint = color(for: report.pressure)
    let fraction = report.totalBytes > 0 ? Double(report.usedBytes) / Double(report.totalBytes) : 0
    return VStack(alignment: .leading, spacing: 10) {
      Label(L10n.text(report.pressure.title), systemImage: report.pressure.symbol)
        .font(.headline).foregroundStyle(tint)
      ProgressView(value: min(max(fraction, 0), 1)).tint(tint)
      Text(
        "\(ByteCount.string(report.usedBytes)) / \(ByteCount.string(report.totalBytes)) • "
          + "\(L10n.text("còn trống")) \(ByteCount.string(report.freeBytes))"
      )
      .font(.caption).foregroundStyle(.secondary).monospacedDigit()
      if report.purgeableBytes >= guardianGibibyte {
        Text(
          "\(L10n.text("Trong đó macOS có thể tự giải phóng")) \(ByteCount.string(report.purgeableBytes)) \(L10n.text("(cache hệ thống, bản chụp cũ). Con số này vẫn nằm trên ổ cho đến khi macOS cần chỗ — đây là lý do \"Dữ liệu hệ thống\" có thể rất lớn."))"
        ).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
      }
      if model.potentialBytes > 0 {
        Text(
          "\(L10n.text("Có thể lấy lại tới")) \(ByteCount.string(model.potentialBytes))"
        ).font(.callout)
      }
    }
    .padding(.vertical, 6)
  }

  private func recommendationRow(_ item: GuardianRecommendation) -> some View {
    HStack(alignment: .top, spacing: 14) {
      VStack(alignment: .leading, spacing: 4) {
        Text(L10n.text(item.title)).fontWeight(.medium)
        Text(L10n.text(item.detail)).font(.caption).foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }
      Spacer()
      VStack(alignment: .trailing, spacing: 6) {
        Text(ByteCount.string(item.bytes)).monospacedDigit().fontWeight(.semibold)
        actionButton(for: item.action)
      }
    }
    .padding(.vertical, 6)
  }

  @ViewBuilder
  private func actionButton(for action: GuardianAction) -> some View {
    switch action {
    case .cloudMirror(let finding):
      Button(L10n.text("Hiện trong Finder")) {
        NSWorkspace.shared.activateFileViewerSelecting([finding.url])
      }
      if finding.provider == .iCloudDrive {
        Button(L10n.text("Chuyển sang chỉ trên iCloud")) { evictCandidate = finding }
          .disabled(model.isEvicting)
      }
    case .quickClean:
      Button(L10n.text("Mở Dọn nhanh"), action: openQuickClean)
    case .devVM(let vm):
      Button(L10n.text("Sao chép lệnh dọn")) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(vm.command, forType: .string)
      }
      .help(L10n.text("Dán vào Terminal. Macinity không tự chạy lệnh này."))
      Button(L10n.text("Hiện trong Finder")) {
        NSWorkspace.shared.activateFileViewerSelecting([vm.url])
      }
    case .localSnapshots:
      Button(L10n.text("Sao chép lệnh dọn")) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(LocalSnapshotReader.thinCommand, forType: .string)
      }
      .help(L10n.text("Dán vào Terminal. Cần mật khẩu quản trị; Macinity không tự chạy lệnh này."))
    case .emptyTrash:
      Button(L10n.text("Mở Thùng rác")) {
        NSWorkspace.shared.open(
          FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash"))
      }
    }
  }
}

import MacinityCore
import SwiftUI

struct StorageAnalyzerView: View {
  @AppStorage(AppLanguage.storageKey) private var languageCode = AppLanguage.defaultLanguage
    .rawValue
  @ObservedObject var model: AnalyzerViewModel
  @State private var showsError = false

  var body: some View {
    VStack(spacing: 0) {
      PageHeader(
        title: "Phân tích dung lượng",
        subtitle: model.rootURL.path,
        symbol: "internaldrive",
        value: model.snapshot.map { ByteCount.string($0.scannedBytes) } ?? "—",
        valueLabel: "đã phân tích"
      )
      Divider()
      if let snapshot = model.snapshot {
        ScrollView {
          VStack(alignment: .leading, spacing: 24) {
            summary(snapshot)
            TreemapView(entries: snapshot.topFolders)
              .frame(height: 210)
            if model.comparison != nil {
              deltaSection
            }
            categorySection(snapshot)
            entrySection("Thư mục lớn nhất", entries: snapshot.topFolders)
            entrySection("Tệp lớn trên 100 MB", entries: snapshot.largeFiles)
          }
          .padding(24)
        }
      } else {
        EmptyStateView(
          title: "Chưa có dữ liệu phân tích",
          symbol: "chart.pie",
          detail:
            "Quét thư mục người dùng hoặc chọn một ổ đĩa khác để tìm nơi đang chiếm dung lượng."
        )
      }
      Divider()
      VStack(alignment: .leading, spacing: 8) {
        ScanFolderPicker(selection: $model.folder, presets: ScanFolder.measurePresets, readOnly: true, showsPath: false)
          .disabled(model.isScanning)
      HStack {
        if model.isScanning { ProgressView().controlSize(.small) }
        Text(L10n.text(model.status)).font(.callout).lineLimit(1)
        Spacer()
        if model.isScanning {
          Button("Dừng") { model.cancel() }
        } else {
          Button("Quét dung lượng") { model.scan() }.buttonStyle(.borderedProminent)
        }
      }
      }
      .padding(18)
    }
    .alert("Không thể phân tích", isPresented: $showsError) {
      Button("Đóng", role: .cancel) {}
    } message: {
      Text(L10n.text(model.errorMessage ?? ""))
    }
    .onChange(of: model.errorMessage) { showsError = $0 != nil }
  }

  private var deltaSection: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text(L10n.text("Storage Growth Detective")).font(.title2).fontWeight(.semibold)
      if let comparison = model.comparison {
        Text(L10n.text(comparison.status)).font(.callout).foregroundStyle(.secondary)
        if let date = comparison.previousDate {
          Text(
            date.formatted(
              .dateTime.year().month().day().hour().minute().locale(
                AppLanguage(rawValue: languageCode)?.locale ?? AppLanguage.defaultLanguage.locale))
          )
          .font(.caption)
        }
        if comparison.deltas.isEmpty { Text(L10n.text("No comparable folder deltas to display.")) }
      }
      ForEach(model.folderDeltas.prefix(10)) { delta in
        HStack {
          Image(systemName: delta.bytes > 0 ? "arrow.up.right" : "arrow.down.right")
            .foregroundStyle(delta.bytes > 0 ? MacinityTheme.caution : MacinityTheme.positive)
          Text(delta.path).lineLimit(1).help(delta.path)
          Spacer()
          Text((delta.bytes > 0 ? "+" : "−") + ByteCount.string(abs(delta.bytes))).monospacedDigit()
        }
      }
    }
  }

  private func summary(_ snapshot: StorageSnapshot) -> some View {
    HStack(spacing: 12) {
      MetricCard(title: "Tệp đã quét", value: snapshot.fileCount.formatted(), symbol: "doc.on.doc")
      MetricCard(
        title: "Dung lượng", value: ByteCount.string(snapshot.scannedBytes), symbol: "internaldrive"
      )
      MetricCard(
        title: "Không thể đọc", value: snapshot.inaccessibleCount.formatted(), symbol: "lock")
    }
  }

  private func categorySection(_ snapshot: StorageSnapshot) -> some View {
    VStack(alignment: .leading, spacing: 12) {
      Text("Phân loại dữ liệu").font(.title2).fontWeight(.semibold)
      ForEach(snapshot.categories) { usage in
        HStack(spacing: 10) {
          Image(systemName: usage.category.symbol).frame(width: 22).foregroundStyle(MacinityTheme.info)
          Text(L10n.text(usage.category.rawValue)).frame(width: 100, alignment: .leading)
          ProgressView(value: Double(usage.bytes), total: Double(max(snapshot.scannedBytes, 1)))
          Text(ByteCount.string(usage.bytes)).frame(width: 90, alignment: .trailing)
            .foregroundStyle(.secondary)
        }
      }
    }
  }

  private func entrySection(_ title: String, entries: [StorageEntry]) -> some View {
    VStack(alignment: .leading, spacing: 10) {
      Text(L10n.text(title)).font(.title2).fontWeight(.semibold)
      if entries.isEmpty {
        Text("Không tìm thấy mục phù hợp.").foregroundStyle(.secondary)
      } else {
        ForEach(entries.prefix(30)) { entry in
          HStack(spacing: 10) {
            Image(systemName: entry.url.hasDirectoryPath ? "folder" : "doc").foregroundStyle(MacinityTheme.info)
              .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
              Text(entry.name).lineLimit(1)
              Text(entry.url.deletingLastPathComponent().path).font(.caption).foregroundStyle(
                .secondary
              ).lineLimit(1)
            }
            Spacer()
            Text(ByteCount.string(entry.bytes)).monospacedDigit().foregroundStyle(.secondary)
            Button {
              model.reveal(entry.url)
            } label: {
              Image(systemName: "magnifyingglass")
            }
            .buttonStyle(.borderless).help("Hiển thị trong Finder")
          }
          .padding(.vertical, 4)
          Divider()
        }
      }
    }
  }
}

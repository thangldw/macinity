import MacinityCore
import SwiftUI

public struct PhotoOrganizerUtilityView: View {
  @StateObject private var model = PhotoOrganizerViewModel()
  @State private var confirms = false
  @State private var confirmsUndo = false
  public init() {}

  public var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(
        L10n.text(
          "Sorts photos into folders named YYYYMM (for example 202405) inside the chosen folder. Files are moved, never copied or deleted, nothing is overwritten, and the last sort can be undone."
        )
      ).font(.caption).foregroundStyle(.secondary)
      Text(L10n.text("Videos (MOV, MP4, M4V) are sorted too, by recording date."))
        .font(.caption).foregroundStyle(.secondary)
      Text(L10n.text("Files stored only in the cloud are skipped, so nothing is downloaded."))
        .font(.caption).foregroundStyle(.secondary)
      ScanFolderPicker(selection: $model.location, presets: ScanFolder.imagePresets, sorting: true)
        .disabled(model.isMoving)
      HStack(spacing: 12) {
        Picker(L10n.text("Date"), selection: $model.mode) {
          Text(L10n.text("Date taken (else created)")).tag(OrganizeDateMode.taken)
          Text(L10n.text("Date created")).tag(OrganizeDateMode.created)
        }.frame(maxWidth: 300).disabled(model.isMoving)
        Toggle(L10n.text("Include subfolders"), isOn: $model.includeSubfolders).disabled(model.isMoving)
        Button(L10n.text("Preview")) { model.preview() }.disabled(model.isWorking)
        if model.isWorking {
          ProgressView().controlSize(.small)
          if !model.isMoving { Button(L10n.text("Cancel")) { model.cancelPreview() } }
        }
      }
      if let message = model.summary { Text(message).font(.callout) }
      if let error = model.errorMessage { Text(error).font(.caption).foregroundStyle(.red) }
      if let plan = model.plan {
        if plan.moves.isEmpty {
          Text(L10n.text("Nothing to sort in this folder.")).foregroundStyle(.secondary)
        } else {
          List {
            ForEach(plan.months.keys.sorted(by: >), id: \.self) { month in
              Section("\(month) — \(plan.months[month] ?? 0)") {
                ForEach(plan.moves.filter { $0.month == month }.prefix(5)) { move in
                  HStack {
                    Text(move.source.lastPathComponent).lineLimit(1)
                    Spacer()
                    Text(sourceLabel(move.dateSource)).font(.caption).foregroundStyle(.secondary)
                  }
                }
              }
            }
          }.frame(minHeight: 240)
        }
        Text(
          String(
            format: L10n.text("%lld to move, %lld already in place, %lld without a date."),
            plan.moves.count, plan.alreadyOrganized, plan.undated)
        ).font(.caption).foregroundStyle(.secondary)
        HStack {
          Spacer()
          Button(L10n.text("Sort into folders")) { confirms = true }
            .disabled(plan.moves.isEmpty || model.isWorking)
        }
      }
      if let journal = model.lastJournal {
        Divider()
        HStack {
          Text(
            String(
              format: L10n.text("Last sort: %lld photos on %@."), journal.entries.count,
              journal.createdAt.formatted(date: .abbreviated, time: .shortened)))
          Spacer()
          Button(L10n.text("Undo last sort")) { confirmsUndo = true }.disabled(model.isWorking)
        }.font(.callout)
      }
      Spacer(minLength: 0)
    }
    .padding(.top, 8)
    .alert(L10n.text("Sort these photos into month folders?"), isPresented: $confirms) {
      Button(L10n.text("Sort into folders")) { model.apply() }
      Button(L10n.text("Cancel"), role: .cancel) {}
    } message: {
      Text(
        String(
          format: L10n.text("%lld photos will be moved. You can undo this afterwards."),
          model.plan?.moves.count ?? 0))
    }
    .alert(L10n.text("Undo the last sort?"), isPresented: $confirmsUndo) {
      Button(L10n.text("Undo last sort")) { model.undoLast() }
      Button(L10n.text("Cancel"), role: .cancel) {}
    }
  }

  private func sourceLabel(_ source: OrganizeDateSource) -> String {
    switch source {
    case .metadata: L10n.text("taken")
    case .created: L10n.text("created")
    case .modified: L10n.text("modified")
    }
  }
}

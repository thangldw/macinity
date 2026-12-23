import MacinityCore
import MacinityStorage
import SwiftUI

/// The first page: how the Mac is doing in everyday words, then the things people come to do.
struct HomeView: View {
  // L10n returns plain strings, so static page copy must observe language changes.
  @AppStorage(AppLanguage.storageKey) private var languageCode = AppLanguage.defaultLanguage
    .rawValue
  @AppStorage("macinity.fileTab") private var fileTab = "SHA-256"
  @ObservedObject var coordinator: MacinityCoordinator
  @State private var showsDetails = false

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 22) {
        HomeStatusCard(model: MacinityRuntime.shared.monitoring) {
          coordinator.open(.section($0))
        }
        Text(L10n.text("What would you like to do?")).font(.title2.bold())
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 250), spacing: 14)], spacing: 14) {
          task("Free up space", "Clear caches and find large files", "sparkles", .clean) {
            coordinator.open(.section(.storage))
          }
          task("My Mac feels slow", "Find out what is keeping it busy", "tortoise.fill", .activity) {
            coordinator.open(.section(.diagnostics))
          }
          task("Tidy my photos", "Sort photos into month folders", "photo.fill", .connect) {
            fileTab = "Sort Photos by Month"
            coordinator.open(.section(.fileUtilities))
          }
          task("Find old notes", "Screenshots and photos of text", "doc.text.viewfinder", .tools) {
            fileTab = "Notes & Screenshots"
            coordinator.open(.section(.fileUtilities))
          }
          task("Is my Mac safe?", "Check the built-in protections", "lock.shield.fill", .health) {
            coordinator.open(.section(.security))
          }
          task("Wi-Fi is acting up", "See where the connection fails", "wifi", .home) {
            coordinator.open(.section(.networkTools))
          }
        }
        DisclosureGroup(isExpanded: $showsDetails) {
          if showsDetails {
            VStack(alignment: .leading, spacing: 20) {
              ActionCenterView(coordinator: coordinator)
              MonitoringOverviewView(model: MacinityRuntime.shared.monitoring)
            }.padding(.top, 14)
          }
        } label: {
          Text(L10n.text("Details for the curious")).font(.headline)
        }
        Text(L10n.text("Runs locally. No telemetry. Nothing is deleted automatically."))
          .font(.caption).foregroundStyle(MacinityTheme.secondary)
      }.padding(28).frame(maxWidth: 1100, alignment: .leading).frame(maxWidth: .infinity)
    }.background(MacinityTheme.canvas)
      .environment(
        \.locale, AppLanguage(rawValue: languageCode)?.locale ?? AppLanguage.defaultLanguage.locale
      )
      .onAppear { coordinator.refreshSummaries() }
  }

  private func task(
    _ title: String, _ detail: String, _ symbol: String, _ area: MacinityArea,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      HStack(spacing: 14) {
        Image(systemName: symbol).font(.system(size: 20, weight: .semibold))
          .foregroundStyle(.white).frame(width: 46, height: 46)
          .background(area.tint, in: RoundedRectangle(cornerRadius: 15))
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 3) {
          Text(L10n.text(title)).font(.headline)
          Text(L10n.text(detail)).font(.callout).foregroundStyle(MacinityTheme.secondary)
        }.fixedSize(horizontal: false, vertical: true)
        Spacer(minLength: 0)
      }
      .macinitySurface(padding: 16)
      .contentShape(Rectangle())
    }
    .buttonStyle(HomeCardStyle())
  }
}

private struct HomeCardStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.scaleEffect(configuration.isPressed ? 0.98 : 1)
  }
}

/// Only states what was actually observed: without a fresh reading it says it is still looking.
private struct HomeStatusCard: View {
  @ObservedObject var model: MonitoringViewModel
  let open: (MacinitySection) -> Void

  private var mood: (face: String, title: String, detail: String, fill: Color, line: Color) {
    let heat = model.snapshot?.hardware.reading.thermal.value
    if model.diskPressure == .critical {
      return ("😵", "Your disk is almost full", "Free some space soon so apps keep working.",
        MacinityTheme.criticalFill, MacinityTheme.criticalLine)
    }
    if let heat, heat == .serious || heat == .critical {
      return ("🥵", "Your Mac is running hot", "It may slow itself down to cool off.",
        MacinityTheme.cautionFill, MacinityTheme.cautionLine)
    }
    if model.diskPressure == .low {
      return ("😕", "Disk space is getting low", "A quick clean can help.",
        MacinityTheme.cautionFill, MacinityTheme.cautionLine)
    }
    if model.diskPressure == nil {
      return ("🙂", "Taking a look at your Mac…", "Readings appear in a few seconds.",
        MacinityTheme.infoFill, MacinityTheme.infoLine)
    }
    return ("😊", "Disk space looks good", "Pick something below whenever you like.",
      MacinityTheme.positiveFill, MacinityTheme.positiveLine)
  }

  var body: some View {
    let mood = mood
    VStack(alignment: .leading, spacing: 16) {
      HStack(spacing: 18) {
        Text(mood.face).font(.system(size: 56)).accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 4) {
          Text(L10n.text(mood.title)).font(.system(size: 28, weight: .bold))
          Text(L10n.text(mood.detail)).foregroundStyle(MacinityTheme.secondary)
        }.fixedSize(horizontal: false, vertical: true)
        Spacer(minLength: 0)
      }
      if let capacity = model.snapshot?.hardware.reading.capacity.value,
        capacity.totalBytes > 0, capacity.availableBytes <= capacity.totalBytes
      {
        VStack(alignment: .leading, spacing: 6) {
          ProgressView(
            value: Double(capacity.totalBytes - capacity.availableBytes),
            total: Double(capacity.totalBytes)
          ).accessibilityLabel(L10n.text("Used storage"))
          Button {
            open(.storage)
          } label: {
            Text(
              String(
                format: L10n.text("%@ free of %@"), monitoringBytes(capacity.availableBytes),
                monitoringBytes(capacity.totalBytes)))
          }.buttonStyle(.link)
        }
      }
    }
    .macinityToneCard(fill: mood.fill, line: mood.line, padding: 22)
  }
}

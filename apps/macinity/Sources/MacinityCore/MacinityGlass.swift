import SwiftUI

// Liquid Glass belongs to the layer that floats above content: sidebar, tabs and main buttons.
// Cards stay opaque so text keeps its contrast. Before macOS 26 every helper draws the flat look.
extension View {
  /// The main action on a page.
  @ViewBuilder
  public func macinityProminentButton() -> some View {
    if #available(macOS 26.0, *) {
      buttonStyle(.glassProminent).tint(MacinityTheme.action)
    } else {
      buttonStyle(.borderedProminent).tint(MacinityTheme.action)
    }
  }

  /// A clickable control on the navigation layer. `fill` marks the selected item; it is painted
  /// solid because tinted glass turns grey in inactive windows and hides white text.
  @ViewBuilder
  public func macinityGlassControl<S: Shape>(fill: Color? = nil, in shape: S) -> some View {
    if #available(macOS 26.0, *), fill == nil {
      glassEffect(.regular.interactive(), in: shape)
    } else {
      background(fill ?? MacinityTheme.surface, in: shape)
        .overlay {
          shape.stroke(fill == nil ? MacinityTheme.border : .clear, lineWidth: 1)
            .allowsHitTesting(false)
        }
    }
  }

  /// Leaves the sidebar to the system glass where it exists.
  @ViewBuilder
  public func macinitySidebarBackground() -> some View {
    if #available(macOS 26.0, *) {
      self
    } else {
      background(MacinityTheme.sidebar)
    }
  }

  /// Lets the sidebar and page colours reach the top of the window. macOS otherwise fills the
  /// title and tab strip with white in inactive windows, a band above the cream page.
  @ViewBuilder
  public func macinityToolbarBackground() -> some View {
    if #available(macOS 26.0, *) {
      toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
    } else {
      self
    }
  }

  /// Pins a bar above the content; on macOS 26 the content stops at the bar.
  @ViewBuilder
  public func macinityTopBar<Bar: View>(@ViewBuilder _ bar: () -> Bar) -> some View {
    if #available(macOS 26.0, *) {
      // The page colour sits behind the bar and the title above it: glass alone let large text
      // scroll visibly through both. The frame keeps that backing on pages without tabs.
      safeAreaBar(edge: .top, spacing: 0) {
        VStack(spacing: 0) { bar() }
          .frame(maxWidth: .infinity)
          .background(MacinityTheme.canvas, ignoresSafeAreaEdges: .top)
      }
      .scrollEdgeEffectStyle(.soft, for: .top)
    } else {
      VStack(spacing: 0) {
        bar()
        self
      }
    }
  }
}

/// Lets neighbouring glass controls share one rendering pass and blend together.
public struct MacinityGlassGroup<Content: View>: View {
  private let spacing: CGFloat
  private let content: Content

  public init(spacing: CGFloat, @ViewBuilder content: () -> Content) {
    self.spacing = spacing
    self.content = content()
  }

  public var body: some View {
    if #available(macOS 26.0, *) {
      GlassEffectContainer(spacing: spacing) { content }
    } else {
      content
    }
  }
}

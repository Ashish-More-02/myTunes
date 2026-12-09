import SwiftUI
import AppKit

// MARK: - Glass building blocks

/// Blurs whatever is *behind the window* (desktop, other apps): the real "glass" layer.
struct VisualEffectBackground: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow
    var scheme: ColorScheme

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.state = .active // stay glassy even when the window is not focused
        update(view)
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        update(view)
    }

    private func update(_ view: NSVisualEffectView) {
        view.material = material
        view.blendingMode = blendingMode
        view.appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
    }
}

/// Which kind of surface is being painted; glass styles treat each differently.
enum ThemeSurface {
    case window   // full-window backdrop
    case panel    // sidebar, cards, settings sections
    case bar      // player bar
}

private struct ThemedSurfaceModifier<S: InsettableShape>: ViewModifier {
    @Environment(\.themeStyle) private var style
    let surface: ThemeSurface
    let scheme: ColorScheme
    let shape: S

    func body(content: Content) -> some View {
        content.background(background)
    }

    @ViewBuilder
    private var background: some View {
        if style.isGlass {
            glass
        } else {
            shape.fill(solidColor)
        }
    }

    private var solidColor: Color {
        switch surface {
        case .window: return Theme.background(scheme)
        case .panel: return Theme.panel(scheme)
        case .bar: return Theme.barBackground(scheme)
        }
    }

    @ViewBuilder
    private var glass: some View {
        switch surface {
        case .window:
            ZStack {
                VisualEffectBackground(
                    material: scheme == .dark ? .hudWindow : .underWindowBackground,
                    scheme: scheme
                )
                style.windowTint
            }
            .clipShape(shape)
        case .panel, .bar:
            ZStack {
                shape.fill(surface == .bar ? .regularMaterial : .ultraThinMaterial)
                shape.fill(style.panelTint)
                // Bright top edge, faint bottom edge: the light catching the glass.
                shape.strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(scheme == .dark ? 0.22 : 0.7),
                            Color.white.opacity(scheme == .dark ? 0.04 : 0.15)
                        ],
                        startPoint: .top, endPoint: .bottom
                    ),
                    lineWidth: 1
                )
            }
            .shadow(color: .black.opacity(scheme == .dark ? 0.25 : 0.08), radius: 12, y: 4)
        }
    }
}

extension View {
    /// Paints a theme surface: solid colour for classic styles, blurred glass for glass styles.
    func themedSurface(_ surface: ThemeSurface, scheme: ColorScheme) -> some View {
        modifier(ThemedSurfaceModifier(surface: surface, scheme: scheme, shape: Rectangle()))
    }

    func themedSurface(_ surface: ThemeSurface, scheme: ColorScheme, radius: CGFloat) -> some View {
        modifier(ThemedSurfaceModifier(surface: surface, scheme: scheme, shape: Squircle(radius: radius)))
    }
}

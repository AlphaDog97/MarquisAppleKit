import AppDesignTokens
import SwiftUI

struct ArcMenuInlineSurface: View {
    @Environment(\.appTheme) private var theme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)

    var body: some View {
        // Cover the original button beneath the glass without moving its card.
        shape.fill(theme.surface)
            .overlay { material }
            .overlay { shape.strokeBorder(theme.border, lineWidth: 0.5) }
            .shadow(color: .black.opacity(0.10), radius: 8, y: 3)
            .allowsHitTesting(false)
    }

    @ViewBuilder
    private var material: some View {
        if !reduceTransparency {
            #if compiler(>=6.2) && (os(iOS) || os(macOS))
            if #available(iOS 26.0, macOS 26.0, *) {
                Color.clear.glassEffect(.regular, in: shape)
            } else {
                shape.fill(.regularMaterial)
            }
            #else
            shape.fill(.regularMaterial)
            #endif
        }
    }
}

extension ArcMenuInlineLayout {
    @MainActor
    func transition(origin: UnitPoint, reduceMotion: Bool) -> AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: morph(origin: origin, closing: false).animation(AppMotion.spring),
            removal: morph(origin: origin, closing: true).animation(.easeInOut(duration: 0.22))
        )
    }

    @MainActor
    private func morph(origin: UnitPoint, closing: Bool) -> AnyTransition {
        .modifier(
            active: ArcMenuInlineMorph(layout: self, origin: origin, collapsed: true, closing: closing),
            identity: ArcMenuInlineMorph(layout: self, origin: origin, collapsed: false, closing: closing)
        )
    }
}

private struct ArcMenuInlineMorph: ViewModifier {
    let layout: ArcMenuInlineLayout
    let origin: UnitPoint
    let collapsed: Bool
    let closing: Bool
    @Environment(\.appTheme) private var theme

    func body(content: Content) -> some View {
        let size = layout.frame.size
        content
            // Clear the actions before the underlying launch status becomes readable.
            .opacity(closing && collapsed ? 0 : 1)
            .animation(closing ? .easeOut(duration: 0.13) : nil, value: collapsed)
            .overlay {
                // The positioned view spans the host. Only tint the menu over its trigger.
                RoundedRectangle(cornerRadius: collapsed ? size.height / 2 : 18, style: .continuous)
                    .fill(theme.primary.opacity(collapsed ? 1 : 0))
                    .frame(width: size.width, height: size.height)
                    .position(x: layout.frame.midX, y: layout.frame.midY)
                    .allowsHitTesting(false)
            }
            .scaleEffect(x: collapsed ? layout.source.width / size.width : 1,
                         y: collapsed ? layout.source.height / size.height : 1,
                         anchor: origin)
            .opacity(collapsed ? 0 : 1)
    }
}

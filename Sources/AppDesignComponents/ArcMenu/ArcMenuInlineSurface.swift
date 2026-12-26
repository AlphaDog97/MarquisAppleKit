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
    func transition(reduceMotion: Bool) -> AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: morph(closing: false).animation(AppMotion.spring),
            removal: morph(closing: true).animation(.easeInOut(duration: 0.22))
        )
    }

    @MainActor
    private func morph(closing: Bool) -> AnyTransition {
        .modifier(
            active: ArcMenuInlineMorph(layout: self, collapsed: true, closing: closing),
            identity: ArcMenuInlineMorph(layout: self, collapsed: false, closing: closing)
        )
    }
}

private struct ArcMenuInlineMorph: ViewModifier {
    let layout: ArcMenuInlineLayout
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
                // Carry the button tint through the handoff, keeping the two sets of text apart.
                RoundedRectangle(cornerRadius: collapsed ? size.height / 2 : 18, style: .continuous)
                    .fill(theme.primary.opacity(collapsed ? 1 : 0))
                    .allowsHitTesting(false)
            }
            .scaleEffect(x: collapsed ? layout.source.width / size.width : 1,
                         y: collapsed ? layout.source.height / size.height : 1)
            .opacity(collapsed ? 0 : 1)
    }
}

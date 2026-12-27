import AppDesignTokens
import SwiftUI

public extension View {
    /// Presents a modal panel that expands from the top center of a screen-sized view.
    ///
    /// Apply this outside scrolling content. Multiple children stack vertically in one panel.
    /// The panel stays mounted while hidden to measure its size before presentation.
    /// Set the binding to false to close the panel from within.
    /// Tapping the backdrop or using the accessibility escape gesture also clears the binding.
    ///
    /// - Parameters:
    ///   - backgroundBlurRadius: Nonnegative blur radius in points. Reduce Motion disables it.
    ///   - backdropOpacity: Opacity of the black backdrop, from 0 to 1. Zero still allows dismissal.
    ///   - panelShadow: An optional shadow on the animated panel surface.
    func islandPresentation<Panel: View>(
        isPresented: Binding<Bool>,
        backgroundBlurRadius: CGFloat = 6,
        backdropOpacity: Double = 0.24,
        panelShadow: ShadowStyle? = nil,
        @ViewBuilder content: () -> Panel
    ) -> some View {
        precondition(backgroundBlurRadius.isFinite && backgroundBlurRadius >= 0)
        precondition((0...1).contains(backdropOpacity))
        return modifier(IslandPresentationModifier(
            isPresented: isPresented,
            backgroundBlurRadius: backgroundBlurRadius,
            backdropOpacity: backdropOpacity,
            panelShadow: panelShadow,
            panel: VStack(content: content)
        ))
    }
}

private struct IslandPresentationModifier<Panel: View>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var isPresented: Bool
    let backgroundBlurRadius: CGFloat
    let backdropOpacity: Double
    let panelShadow: ShadowStyle?
    let panel: Panel

    func body(content: Content) -> some View {
        content
            .blur(radius: isPresented && !reduceMotion ? backgroundBlurRadius : 0)
            .allowsHitTesting(!isPresented)
            .accessibilityHidden(isPresented)
            .overlay {
                GeometryReader { geometry in
                    presentation(topInset: geometry.safeAreaInsets.top)
                }
                .allowsHitTesting(isPresented)
            }
            .animation(
                reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.46, bounce: 0),
                value: isPresented
            )
    }

    private func presentation(topInset: CGFloat) -> some View {
        let topPadding: CGFloat = 8
        let islandHeight = min(38, topInset * 0.6)

        return ZStack(alignment: .top) {
            if isPresented {
                Color.black.opacity(backdropOpacity)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture(perform: dismiss)
                    .accessibilityHidden(true)
                    .transition(.opacity)
                    .zIndex(1)
            }

            panel
                .frame(maxWidth: 460)
                .modifier(IslandPanelReveal(
                    progress: reduceMotion || isPresented ? 1 : 0,
                    islandHeight: islandHeight,
                    islandDistance: topPadding + (topInset + islandHeight) / 2,
                    panelShadow: panelShadow
                ))
                .opacity(reduceMotion && !isPresented ? 0 : 1)
                .accessibilityHidden(!isPresented)
                .accessibilityAddTraits(.isModal)
                .accessibilityAction(.escape, dismiss)
                .padding(.horizontal, 10)
                .padding(.top, topPadding)
                .zIndex(2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func dismiss() {
        isPresented = false
    }
}

private struct IslandPanelReveal: ViewModifier, Animatable {
    @Environment(\.appTheme) private var theme
    nonisolated var progress: CGFloat
    let islandHeight: CGFloat
    let islandDistance: CGFloat
    let panelShadow: ShadowStyle?

    nonisolated var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        let expansion = phase(0.1...0.8)
        let reveal = phase(0.6...1)
        let mask = IslandPanelMask(expansion: expansion, islandHeight: islandHeight)

        // Keep the content inside the growing surface, including when the spring reverses.
        content
            .scaleEffect(max(0.8, expansion), anchor: .top)
            .offset(y: -4 * (1 - reveal))
            .blur(radius: 3 * (1 - reveal))
            .opacity(reveal)
            .background {
                if panelShadow == nil { theme.surface }
                Color.black.opacity(1 - expansion)
            }
            .clipShape(mask)
            .background {
                // Draw the shadow outside the clip so it follows the panel, not its children.
                if let panelShadow {
                    mask.fill(theme.surface.shadow(panelShadow))
                        .allowsHitTesting(false)
                }
            }
            .contentShape(mask)
            .offset(y: -islandDistance * (1 - expansion))
            .opacity(phase(0.14...0.36))
    }

    private func phase(_ range: ClosedRange<CGFloat>) -> CGFloat {
        let t = min(1, max(0, (progress - range.lowerBound) / (range.upperBound - range.lowerBound)))
        return t * t * (3 - 2 * t)
    }
}

private struct IslandPanelMask: Shape {
    let expansion: CGFloat
    let islandHeight: CGFloat

    func path(in rect: CGRect) -> Path {
        let islandWidth = min(islandHeight * 3.5, rect.width)
        // Spread horizontally first so the height collapses faster on the way back.
        let remaining = 1 - expansion
        let width = rect.width - (rect.width - islandWidth) * remaining * remaining
        let height = rect.height - (rect.height - min(islandHeight, rect.height)) * remaining
        let frame = CGRect(x: rect.midX - width / 2, y: rect.minY, width: width, height: height)
        let radius = min(height / 2, 16 + 12 * remaining)
        return Path(roundedRect: frame, cornerRadius: radius, style: .continuous)
    }
}

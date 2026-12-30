import AppDesignTokens
import SwiftUI

struct ArcMenuRequest {
    let source: Anchor<CGRect>
    let count: Int
    let labelSizes: [ArcMenuStyle: CGSize]
    let dismiss: @MainActor () -> Void
    let rows: @MainActor () -> AnyView
    let fan: (@MainActor (ArcMenuFanLayout) -> AnyView)?
    let inline: (@MainActor (ArcMenuInlineLayout) -> AnyView)?

    func fitsFan(diameter: CGFloat) -> Bool {
        // Explicit fans retain their original label scaling.
        guard let labelSize = labelSizes[.fan] else { return true }
        return labelSize.width <= diameter - 4 && labelSize.height <= diameter - 12
    }
}

enum ArcMenuRequestKey: PreferenceKey {
    static var defaultValue: ArcMenuRequest? { nil }

    static func reduce(value: inout ArcMenuRequest?, nextValue: () -> ArcMenuRequest?) {
        value = nextValue() ?? value
    }
}

public extension View {
    /// Host the popup at screen level so a scrolling card or list row cannot clip it.
    func arcMenuContainer() -> some View {
        overlayPreferenceValue(ArcMenuRequestKey.self) { request in
            ArcMenuOverlay(request: request)
        }
        .transformPreference(ArcMenuRequestKey.self) { $0 = nil }
    }
}

private struct ArcMenuOverlay: View {
    let request: ArcMenuRequest?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var direction
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .subheadline) private var diameter: CGFloat = 76
    @ScaledMetric(relativeTo: .body) private var menuWidth: CGFloat = 268
    @ScaledMetric(relativeTo: .body) private var rowHeight: CGFloat = 52

    var body: some View {
        GeometryReader { proxy in
            if let request {
                popup(request, in: proxy)
            }
        }
        .allowsHitTesting(request != nil)
        .animation(reduceMotion ? AppMotion.quick : AppMotion.spring, value: request != nil)
    }

    @ViewBuilder
    private func popup(_ request: ArcMenuRequest, in proxy: GeometryProxy) -> some View {
        let safe = proxy.safeAreaInsets
        let margin = AppSpacing.small
        let bounds = CGRect(
            x: (direction == .leftToRight ? safe.leading : safe.trailing) + margin,
            y: safe.top + margin,
            width: max(0, proxy.size.width - safe.leading - safe.trailing - 2 * margin),
            height: max(0, proxy.size.height - safe.top - safe.bottom - 2 * margin)
        )
        let source = proxy[request.source]
        let origin = UnitPoint(x: source.midX / proxy.size.width, y: source.midY / proxy.size.height)
        if let inline = request.inline, let size = request.labelSizes[.inline], !typeSize.isAccessibilitySize,
           let layout = ArcMenuInlineLayout(source: source, bounds: bounds, count: request.count, labelSize: size) {
            backdrop(request, opacity: 0.03)
            inline(layout)
                .accessibilityAddTraits(.isModal)
                .accessibilityAction(.escape) { request.dismiss() }
                .position(x: source.midX, y: source.midY)
                .transition(layout.transition(origin: origin, reduceMotion: reduceMotion))
        } else {
            backdrop(request, opacity: 0.12)
            if let fan = request.fan, !typeSize.isAccessibilitySize, request.fitsFan(diameter: diameter),
               let layout = ArcMenuFanLayout(source: source, bounds: bounds, count: request.count,
                                             diameter: diameter, gap: margin) {
                let reveal: AnyTransition = reduceMotion
                    ? .opacity
                    : .scale(scale: 0.1, anchor: origin).combined(with: .opacity)
                fan(layout)
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .accessibilityAddTraits(.isModal)
                    .accessibilityAction(.escape) { request.dismiss() }
                    .transition(reveal)
            } else {
                list(request, source: source, bounds: bounds, margin: margin)
            }
        }
    }

    private func backdrop(_ request: ArcMenuRequest, opacity: Double) -> some View {
        Color.black.opacity(opacity)
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .onTapGesture { request.dismiss() }
            .accessibilityHidden(true)
            .transition(.opacity)
    }

    private func list(_ request: ArcMenuRequest, source: CGRect, bounds: CGRect, margin: CGFloat) -> some View {
        let placement = ArcMenuPlacement(
            source: source, bounds: bounds,
            width: min(400, menuWidth),
            estimatedHeight: max(52, rowHeight) * CGFloat(request.count) + 2 * margin,
            gap: margin
        )
        let region = placement.region
        let anchor = UnitPoint(x: placement.originX, y: placement.opensUp ? 1 : 0)
        let reveal: AnyTransition = reduceMotion
            ? .opacity
            : .scale(scale: 0.78, anchor: anchor).combined(with: .opacity)

        return request.rows()
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape) { request.dismiss() }
            .transition(reveal)
            .frame(width: region.width, height: region.height,
                   alignment: placement.opensUp ? .bottom : .top)
            .position(x: region.midX, y: region.midY)
    }
}

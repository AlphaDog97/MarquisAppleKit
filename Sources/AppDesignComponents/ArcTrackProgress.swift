import AppDesignTokens
import SwiftUI

/// A normalized progress indicator with a marker traveling along a dotted arc.
public struct ArcTrackProgress: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let progress: Double
    private let tint: Color
    private let label: Text
    private let tickCount: Int
    private let showsGlow: Bool

    public init(
        progress: Double,
        tint: Color = .accentColor,
        label: Text = Text("Progress"),
        tickCount: Int = 15,
        showsGlow: Bool = true
    ) {
        precondition(tickCount >= 2)
        self.tickCount = tickCount
        self.showsGlow = showsGlow
        self.progress = progress.isNaN ? 0 : min(max(progress, 0), 1)
        self.tint = tint
        self.label = label
    }

    public var body: some View {
        ArcTrackGraphic(progress: progress, tint: tint, tickCount: tickCount, showsGlow: showsGlow)
            .frame(minHeight: 44, idealHeight: 116)
            .animation(reduceMotion ? nil : AppMotion.standard, value: progress)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityValue(Text(progress, format: .percent.precision(.fractionLength(0))))
    }
}

private struct ArcTrackGraphic: View, Animatable {
    @Environment(\.layoutDirection) private var layoutDirection

    nonisolated var progress: Double
    let tint: Color
    let tickCount: Int
    let showsGlow: Bool

    nonisolated var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let isLeftToRight = layoutDirection == .leftToRight

        Canvas { context, size in
            let inset = min(14, size.width / 2)
            func point(at fraction: CGFloat) -> CGPoint {
                let lift = 4 * fraction * (1 - fraction)
                let position = isLeftToRight ? fraction : 1 - fraction
                return CGPoint(
                    x: inset + position * (size.width - 2 * inset),
                    y: size.height * (0.84 - 0.58 * lift)
                )
            }

            for index in 0..<tickCount {
                let fraction = CGFloat(index) / CGFloat(tickCount - 1)
                let center = point(at: fraction)
                let tick = Path(ellipseIn: CGRect(x: center.x - 1.6, y: center.y - 1.6, width: 3.2, height: 3.2))
                context.fill(tick, with: .color(tint.opacity(fraction <= progress ? 0.55 : 0.25)))
            }

            let center = point(at: progress)
            let marker = Path(ellipseIn: CGRect(x: center.x - 7, y: center.y - 7, width: 14, height: 14))
            var glowingContext = context
            if showsGlow {
                glowingContext.addFilter(.shadow(color: tint.opacity(0.8), radius: 10))
            }
            glowingContext.fill(marker, with: .color(tint))
        }
    }
}

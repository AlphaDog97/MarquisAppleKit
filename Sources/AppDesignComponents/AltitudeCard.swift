import SwiftUI

/// A live altitude readout with a scrolling scale and a fixed reference marker.
public struct AltitudeCard: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var height: CGFloat = 256
    @ScaledMetric(relativeTo: .largeTitle) private var readoutSize: CGFloat = 38
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private let title: Text
    private let tint: Color
    private let showsRuler: Bool
    private let meters: Int
    private let dailyChange: Int
    private let readingAnimation = Animation.easeInOut(duration: 0.22)

    /// Both measurements are expressed in meters. The status describes the day's net change.
    public init(
        meters: Int,
        dailyChange: Int,
        title: Text = Text("Altitude"),
        tint: Color = Color(red: 1, green: 0.38, blue: 0.16),
        showsRuler: Bool = true
    ) {
        self.title = title
        self.tint = tint
        self.showsRuler = showsRuler
        self.meters = meters
        self.dailyChange = dailyChange
    }

    public var body: some View {
        let displaysRuler = showsRuler && !dynamicTypeSize.isAccessibilitySize

        VStack(alignment: .leading, spacing: 12) {
            title
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white.opacity(0.68))

            VStack(alignment: .leading, spacing: 4) {
                readout
                changeLabel
            }

            status
        }
        .padding(20)
        .padding(.trailing, displaysRuler ? 84 : 0)
        .frame(maxWidth: .infinity, minHeight: dynamicTypeSize.isAccessibilitySize ? nil : height, alignment: .leading)
        .overlay(alignment: .trailing) {
            if displaysRuler {
                AltitudeRuler(meters: Double(meters), tint: tint)
                    .frame(width: 84)
                    .padding(.trailing, 12)
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
                    .animation(reduceMotion ? nil : readingAnimation, value: meters)
            }
        }
        .background(
            Color(red: 0.08, green: 0.075, blue: 0.085),
            in: RoundedRectangle(cornerRadius: 32)
        )
        .accessibilityElement(children: .combine)
    }

    private var readout: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            RollingNumber(meters, animation: readingAnimation) {
                Text($0, format: .number)
            }
            .font(.system(size: readoutSize, weight: .bold, design: .rounded))

            Text("m")
                .font(.footnote.weight(.semibold))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.55)
        .foregroundStyle(.white)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(meters) meters"))
    }

    private var changeLabel: some View {
        Label {
            Text("\(dailyChange.formatted(.number.sign(strategy: .always(includingZero: false)))) m today")
        } icon: {
            Image(systemName: trendSymbol)
                .imageScale(.small)
        }
        .font(.caption)
        .lineLimit(1)
        .minimumScaleFactor(0.75)
        .foregroundStyle(.white.opacity(0.68))
    }

    private var status: some View {
        Text(dailyChange > 0 ? "Ascending" : dailyChange < 0 ? "Descending" : "Steady")
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .foregroundStyle(.black)
            .background(tint, in: Capsule())
    }

    private var trendSymbol: String {
        if dailyChange > 0 { return "arrow.up.right" }
        if dailyChange < 0 { return "arrow.down.right" }
        return "minus"
    }
}

private struct AltitudeRuler: View, Animatable {
    nonisolated var meters: Double
    let tint: Color

    nonisolated var animatableData: Double {
        get { meters }
        set { meters = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let spacing: CGFloat = 5.5
            let center = size.height / 2
            let currentTick = meters / 2
            let firstTick = (currentTick - center / spacing).rounded(.down)
            let visibleTicks = Int((size.height / spacing).rounded(.up)) + 1

            for offset in 0..<visibleTicks {
                let tick = firstTick + Double(offset)
                let y = center + (currentTick - tick) * spacing
                let isMajor = tick.truncatingRemainder(dividingBy: 5) == 0
                let length: CGFloat = isMajor ? 36 : 24

                var line = Path()
                line.move(to: CGPoint(x: size.width - length, y: y))
                line.addLine(to: CGPoint(x: size.width, y: y))
                context.stroke(line, with: .color(.white.opacity(isMajor ? 0.4 : 0.2)), lineWidth: 1)

                if isMajor {
                    let visibility = min(abs(y - center) / 12, 1)
                    let label = Text(tick * 2, format: .number.precision(.fractionLength(0)))
                        .font(.system(size: 9).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.55 * visibility))
                    context.draw(label, at: CGPoint(x: size.width - length - 5, y: y), anchor: .trailing)
                }
            }
        }
        .mask {
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .white, location: 0.22),
                    .init(color: .white, location: 0.84),
                    .init(color: .clear, location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .overlay(alignment: .trailing) {
            Canvas { context, size in
                let y = size.height / 2
                var marker = Path()
                marker.move(to: CGPoint(x: 0, y: y - 5))
                marker.addLine(to: CGPoint(x: 8, y: y - 1))
                marker.addLine(to: CGPoint(x: size.width, y: y - 1))
                marker.addLine(to: CGPoint(x: size.width, y: y + 1))
                marker.addLine(to: CGPoint(x: 8, y: y + 1))
                marker.addLine(to: CGPoint(x: 0, y: y + 5))
                marker.closeSubpath()
                context.fill(marker, with: .color(tint))
            }
            .frame(width: 55)
        }
    }
}

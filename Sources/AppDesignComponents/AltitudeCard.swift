import SwiftUI

/// A live altitude readout with a scrolling scale and a fixed reference marker.
public struct AltitudeCard: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var height: CGFloat = 256
    @ScaledMetric(relativeTo: .largeTitle) private var readoutSize: CGFloat = 38
    @State private var reading: (previous: Int, current: Int)

    private let meters: Int
    private let dailyChange: Int

    /// Both measurements are expressed in meters. The status describes the day's net change.
    public init(meters: Int, dailyChange: Int) {
        self.meters = meters
        self.dailyChange = dailyChange
        _reading = State(initialValue: (meters, meters))
    }

    public var body: some View {
        HStack(spacing: 8) {
            ZStack(alignment: .leading) {
                VStack(alignment: .leading) {
                    Text("Altitude")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.68))

                    Spacer()

                    status
                }
                .padding(.vertical, 20)
                .frame(maxWidth: .infinity, alignment: .leading)

                readout
                    .overlay(alignment: .bottomLeading) {
                        changeLabel
                            .alignmentGuide(.bottom) { $0[.top] - 4 }
                    }
            }
            .padding(.leading, 20)

            AltitudeRuler(meters: Double(reading.current))
                .frame(width: 84)
                .padding(.trailing, 12)
                .accessibilityHidden(true)
        }
        .frame(height: height)
        .background(
            Color(red: 0.08, green: 0.075, blue: 0.085),
            in: RoundedRectangle(cornerRadius: 32)
        )
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: reading.current)
        .onChange(of: meters) { _, current in
            reading = (reading.current, current)
        }
        .accessibilityElement(children: .combine)
    }

    private var readout: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            AltitudeReadout(
                previous: reading.previous,
                current: reading.current,
                interpolatedMeters: Double(reading.current),
                fontSize: readoutSize
            )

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
            .background(altitudeAccent, in: Capsule())
    }

    private var trendSymbol: String {
        if dailyChange > 0 { return "arrow.up.right" }
        if dailyChange < 0 { return "arrow.down.right" }
        return "minus"
    }
}

private let altitudeAccent = Color(red: 1, green: 0.38, blue: 0.16)

private struct AltitudeReadout: View, Animatable {
    let previous: Int
    let current: Int
    nonisolated var interpolatedMeters: Double
    let fontSize: CGFloat

    nonisolated var animatableData: Double {
        get { interpolatedMeters }
        set { interpolatedMeters = newValue }
    }

    var body: some View {
        let change = Double(current) - Double(previous)
        let progress = change == 0 ? 1 : (interpolatedMeters - Double(previous)) / change
        let fraction = min(max(progress, 0), 1)
        let travel = fontSize * (change >= 0 ? 1.2 : -1.2)

        ZStack(alignment: .leading) {
            Text(previous, format: .number)
                .offset(y: -travel * fraction)
            Text(current, format: .number)
                .offset(y: travel * (1 - fraction))
        }
        .font(.system(size: fontSize, weight: .bold, design: .rounded))
        .monospacedDigit()
        .clipped()
    }
}

private struct AltitudeRuler: View, Animatable {
    nonisolated var meters: Double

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
                context.fill(marker, with: .color(altitudeAccent))
            }
            .frame(width: 55)
        }
    }
}

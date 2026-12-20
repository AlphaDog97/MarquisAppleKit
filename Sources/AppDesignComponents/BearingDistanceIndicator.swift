import AppDesignTokens
import SwiftUI

/// A target on a compass ring. Bearings increase clockwise from the top of the dial.
public struct BearingDistanceIndicator: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rotation: Double

    private let bearing: Double
    private let distanceMeters: Int
    private let tint: Color
    private let label: Text
    private let distanceLabel: (Int) -> Text
    private let maximumDialSize: CGFloat?

    /// Non-finite bearings are displayed at zero degrees. Distance must be nonnegative.
    public init(
        bearing: Angle,
        distanceMeters: Int,
        tint: Color = .accentColor,
        label: Text = Text("Target"),
        maximumDialSize: CGFloat? = nil,
        distanceLabel: @escaping (Int) -> Text = {
            Text(Measurement(value: Double($0), unit: UnitLength.meters),
                 format: .measurement(width: .abbreviated, usage: .asProvided))
        }
    ) {
        self.label = label
        self.maximumDialSize = maximumDialSize
        self.distanceLabel = distanceLabel
        precondition(distanceMeters >= 0)
        self.bearing = BearingRotation.normalized(bearing.degrees)
        self.distanceMeters = distanceMeters
        self.tint = tint
        _rotation = State(initialValue: self.bearing)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            ZStack {
                Circle().strokeBorder(.primary.opacity(0.14), lineWidth: 7)

                Circle()
                    .trim(from: 0.19, to: 0.31)
                    .stroke(tint, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .padding(3.5)
                    .rotationEffect(.degrees(180))

                GeometryReader { proxy in
                    let center = proxy.size.width / 2
                    let radius = center - 3.5
                    ForEach(1...5, id: \.self) { index in
                        Circle()
                            .fill(tint.opacity(0.12 * Double(index)))
                            .frame(width: 4, height: 4)
                            .position(x: center, y: center - radius * CGFloat(index) / 6)
                    }
                    Circle().fill(tint)
                        .frame(width: 22, height: 22)
                        .position(x: center, y: center - radius)
                }

                Circle().fill(.primary).frame(width: 16, height: 16)
            }
            .aspectRatio(1, contentMode: .fit)
            .environment(\.layoutDirection, .leftToRight)
            .padding(11)
            .frame(maxWidth: maximumDialSize)
            .rotationEffect(.degrees(rotation))
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.5), value: rotation)
            .frame(maxWidth: .infinity)
            .onChange(of: bearing) { previous, current in
                rotation += BearingRotation.shortestTurn(from: previous, to: current)
            }

            RollingNumber(distanceMeters, format: distanceLabel)
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(Text("\(distanceLabel(distanceMeters)) at \(bearing, format: .number.precision(.fractionLength(0)))°"))
    }
}

enum BearingRotation {
    static func normalized(_ degrees: Double) -> Double {
        guard degrees.isFinite else { return 0 }
        let remainder = degrees.truncatingRemainder(dividingBy: 360)
        return remainder < 0 ? remainder + 360 : remainder
    }

    static func shortestTurn(from previous: Double, to current: Double) -> Double {
        let delta = normalized(current - previous)
        return delta > 180 ? delta - 360 : delta
    }
}

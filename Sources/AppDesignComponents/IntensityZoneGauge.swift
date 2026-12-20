import AppDesignTokens
import SwiftUI

/// A rolling measurement with numbered intensity bands. The first zone begins below all thresholds.
public struct IntensityZoneGauge: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let value: Int
    private let unit: Text
    private let thresholds: [Int]
    private let tint: Color
    private let chartHeight: CGFloat
    private let zoneLabel: (Int) -> Text

    /// Each strictly ascending threshold is the inclusive lower bound of the next zone.
    public init(
        value: Int,
        unit: Text,
        thresholds: [Int],
        tint: Color = .accentColor,
        chartHeight: CGFloat = 132,
        zoneLabel: @escaping (Int) -> Text = { Text("Zone \($0)") }
    ) {
        precondition(zip(thresholds, thresholds.dropFirst()).allSatisfy(<))
        self.value = value
        self.unit = unit
        self.thresholds = thresholds
        self.tint = tint
        self.chartHeight = chartHeight
        self.zoneLabel = zoneLabel
    }

    var activeZone: Int {
        1 + thresholds.prefix { $0 <= value }.count
    }

    public var body: some View {
        let active = activeZone
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                RollingNumber(value) { Text($0, format: .number) }
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                unit.font(.headline)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)

            GeometryReader { proxy in
                HStack(alignment: .bottom, spacing: 3) {
                    ForEach(1..<(thresholds.count + 2), id: \.self) { zone in
                        let isActive = zone == active
                        let distance = CGFloat(abs(zone - active))
                        let fraction = max(0.25, 1 - distance * 0.23)
                        UnevenRoundedRectangle(topLeadingRadius: 10, topTrailingRadius: 10)
                            .fill(isActive ? tint : Color.primary.opacity(0.11))
                            .overlay(alignment: .top) {
                                if proxy.size.height * fraction >= 24 {
                                    Text(zone, format: .number)
                                        .font(isActive ? .headline : .caption)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.45)
                                        .padding(.top, 4)
                                }
                            }
                            .frame(height: proxy.size.height * fraction)
                    }
                }
                .frame(maxHeight: .infinity, alignment: .bottom)
                .animation(reduceMotion ? nil : AppMotion.spring, value: active)
            }
            .frame(height: chartHeight)
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(zoneLabel(active))
    }
}

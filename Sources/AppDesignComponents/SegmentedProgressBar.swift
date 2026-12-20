import AppDesignTokens
import SwiftUI

/// Fills discrete segments from the leading edge, including partial progress within a segment.
public struct SegmentedProgressBar: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let progress: Double
    let fillColor: Color
    private let segments: Int
    private let track: Color
    private let label: Text
    private let spacing: CGFloat
    private let cornerRadius: CGFloat

    /// Progress uses the unit interval. Each threshold replaces the tint at and above its key.
    public init(
        progress: Double,
        segments: Int,
        tint: Color = .accentColor,
        thresholds: [Double: Color] = [:],
        track: Color = .primary.opacity(0.14),
        label: Text = Text("Progress"),
        spacing: CGFloat = 4,
        cornerRadius: CGFloat = 3
    ) {
        precondition(segments > 0)
        precondition(thresholds.keys.allSatisfy { (0...1).contains($0) })
        let fraction = progress.isNaN ? 0 : min(max(0, progress), 1)
        self.progress = fraction
        self.segments = segments
        self.track = track
        self.label = label
        self.spacing = spacing
        self.cornerRadius = cornerRadius
        let threshold = thresholds.keys.filter { $0 <= fraction }.max()
        fillColor = threshold.flatMap { thresholds[$0] } ?? tint
    }

    public var body: some View {
        GeometryReader { proxy in
            let gap = min(spacing, proxy.size.width / CGFloat(segments) * 0.28)
            track
                .overlay(alignment: .leading) {
                    fillColor.frame(width: proxy.size.width * progress)
                }
                .mask {
                    HStack(spacing: gap) {
                        ForEach(0..<segments, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: cornerRadius)
                        }
                    }
                }
        }
        .frame(idealHeight: 10)
        .animation(reduceMotion ? nil : AppMotion.standard, value: progress)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(Text(progress, format: .percent.precision(.fractionLength(0))))
    }
}

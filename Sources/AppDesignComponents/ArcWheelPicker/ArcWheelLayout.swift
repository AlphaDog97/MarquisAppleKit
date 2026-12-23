import SwiftUI

struct ArcWheelLayout {
    private static let maximumRows = 5
    static let ticksPerRow = 3

    let position: CGFloat
    let center: CGFloat
    private let count: Int
    private let radius: CGFloat

    init(position: CGFloat, count: Int) {
        self.count = count
        self.position = Self.clampedPosition(position, count: count)
        let radius = CGFloat(max(0, min(count, Self.maximumRows) - 1)) / 2
        self.radius = radius
        // At either end, move the marker within the window instead of leaving empty rows.
        center = min(max(self.position, radius), CGFloat(max(0, count - 1)) - radius)
    }

    static func expandedHeight(count: Int, stride: CGFloat) -> CGFloat {
        let padding: CGFloat = count > 1 ? 0.5 : 0
        return (CGFloat(min(count, maximumRows)) + padding) * stride
    }

    var markerOffset: CGFloat { position - center }

    var rowIndices: Range<Int> {
        let first = Int((center - radius).rounded(.down))
        let last = Int((center + radius).rounded(.up))
        return first..<min(count, last + 1)
    }

    var tickIndices: Range<Int> {
        guard count > 1 else { return 0..<0 }
        let rows = rowIndices
        let first = rows.lowerBound * Self.ticksPerRow
        let last = (rows.upperBound - 1) * Self.ticksPerRow
        return first..<(last + 1)
    }

    // Keep the farthest row within the original two-row arc even when the marker is off center.
    func arcDistance(to row: CGFloat) -> CGFloat {
        let maxDepth = CGFloat(Self.maximumRows - 1) / 2
        let reach = radius + abs(markerOffset)
        return (row - position) * maxDepth / max(maxDepth, reach)
    }

    func visibility(at row: CGFloat) -> Double {
        // Fade the minor ticks with the row entering or leaving the window.
        let outerRow = row.rounded(row < center ? .down : .up)
        return Double(min(1, max(0, radius + 1 - abs(outerRow - center))))
    }

    private static func clampedPosition(_ proposed: CGFloat, count: Int) -> CGFloat {
        min(max(0, proposed), CGFloat(max(0, count - 1)))
    }

    static func target(from index: Int, translation: CGFloat, predicted: CGFloat,
                       stride: CGFloat, count: Int) -> Int {
        guard count > 0, stride > 0 else { return 0 }
        let momentum = min(2, max(-2, (predicted - translation) / stride * 0.4))
        let proposed = CGFloat(index) - translation / stride - momentum
        return Int(clampedPosition(proposed, count: count).rounded())
    }

    static func inset(_ distance: CGFloat, stride: CGFloat) -> CGFloat {
        stride * 0.14 * distance * distance
    }
}

/// Interpolate one position so rows, marker and ticks follow the same arc during a snap.
struct ArcWheelTrack<Content: View>: View, Animatable {
    nonisolated var position: CGFloat
    let count: Int
    let content: (ArcWheelLayout) -> Content

    nonisolated var animatableData: CGFloat {
        get { position }
        set { position = newValue }
    }

    var body: some View {
        content(ArcWheelLayout(position: position, count: count))
    }
}

struct ArcWheelTicks: View {
    let layout: ArcWheelLayout
    let stride: CGFloat

    var body: some View {
        ZStack {
            ForEach(layout.tickIndices, id: \.self) { tick in
                let row = CGFloat(tick) / CGFloat(ArcWheelLayout.ticksPerRow)
                let distance = layout.arcDistance(to: row)
                Capsule()
                    .fill(.secondary)
                    .frame(width: tick.isMultiple(of: ArcWheelLayout.ticksPerRow) ? 6 : 3, height: 1)
                    .rotationEffect(.degrees(-Double(distance) * 15))
                    .opacity(layout.visibility(at: row))
                    .offset(x: ArcWheelLayout.inset(distance, stride: stride), y: (row - layout.position) * stride)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

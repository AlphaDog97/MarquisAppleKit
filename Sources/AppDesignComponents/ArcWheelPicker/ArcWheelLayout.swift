import SwiftUI

enum ArcWheelLayout {
    static func position(_ proposed: CGFloat, count: Int) -> CGFloat {
        min(max(0, proposed), CGFloat(max(0, count - 1)))
    }

    static func target(from index: Int, translation: CGFloat, predicted: CGFloat,
                       stride: CGFloat, count: Int) -> Int {
        guard count > 0, stride > 0 else { return 0 }
        let momentum = min(2, max(-2, (predicted - translation) / stride * 0.4))
        let proposed = CGFloat(index) - translation / stride - momentum
        return Int(position(proposed, count: count).rounded())
    }

    static func visibleIndices(at position: CGFloat, count: Int) -> Range<Int> {
        let center = Int(self.position(position, count: count).rounded())
        return max(0, center - 3)..<min(count, center + 4)
    }

    static func inset(_ distance: CGFloat, stride: CGFloat) -> CGFloat {
        stride * 0.14 * distance * distance
    }
}

/// Interpolate the wheel position so a tapped row follows the arc during its snap.
struct ArcWheelRowMotion: AnimatableModifier {
    nonisolated var distance: CGFloat
    let stride: CGFloat

    nonisolated var animatableData: CGFloat {
        get { distance }
        set { distance = newValue }
    }

    func body(content: Content) -> some View {
        let depth = min(3, abs(distance))
        content
            .scaleEffect(1 - 0.075 * depth, anchor: .leading)
            .opacity(Double(max(0, 1 - 0.35 * depth)))
            .offset(x: ArcWheelLayout.inset(distance, stride: stride), y: distance * stride)
    }
}

struct ArcWheelTicks: View, Animatable {
    nonisolated var position: CGFloat
    let stride: CGFloat

    nonisolated var animatableData: CGFloat {
        get { position }
        set { position = newValue }
    }

    var body: some View {
        ZStack {
            ForEach(-10...12, id: \.self) { tick in
                let phase = position.truncatingRemainder(dividingBy: 1)
                let distance = CGFloat(tick) / 3 - phase
                Capsule()
                    .fill(.secondary)
                    .frame(width: tick.isMultiple(of: 3) ? 6 : 3, height: 1)
                    .rotationEffect(.degrees(-Double(distance) * 15))
                    .offset(x: ArcWheelLayout.inset(distance, stride: stride), y: distance * stride)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

import Foundation

/// Resolve only the ticks inside the viewport, independently of the range size.
/// A vertical ruler grows upwards. A horizontal ruler follows the reading direction.
struct RulerTickLayout {
    let center: CGFloat
    let spacing: CGFloat
    let currentTick: Double
    let firstTick: Double
    let count: Int

    init(length: CGFloat, spacing: CGFloat, currentTick: Double) {
        precondition(length.isFinite && length >= 0 && spacing.isFinite && spacing > 0)
        center = length / 2
        self.spacing = spacing
        self.currentTick = currentTick
        firstTick = (currentTick - Double(center / spacing)).rounded(.down)
        count = Int((length / spacing).rounded(.up)) + 1
    }

    func position(of tick: Double, reversed: Bool) -> CGFloat {
        let delta = CGFloat(tick - currentTick) * spacing
        return reversed ? center - delta : center + delta
    }
}

struct RulerScale: Equatable {
    let bounds: ClosedRange<Int>
    let spacing: CGFloat
    let reversed: Bool

    func clamped(_ tick: Int) -> Int {
        min(max(tick, bounds.lowerBound), bounds.upperBound)
    }

    func shifted(_ tick: Int, by offset: Int) -> Int {
        let result = tick.addingReportingOverflow(offset)
        if result.overflow { return offset < 0 ? bounds.lowerBound : bounds.upperBound }
        return clamped(result.partialValue)
    }

    func tick(from origin: Int, distance: CGFloat) -> Int {
        let delta = (distance / spacing).rounded()
        guard let ticks = Int(exactly: reversed ? -delta : delta) else { return origin }
        return shifted(origin, by: ticks)
    }
}

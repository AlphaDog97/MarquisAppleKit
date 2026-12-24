import Foundation

/// One coordinate space for placement and drag hit testing, in physical left-to-right order.
struct ArcMenuFanLayout {
    let source: CGRect
    let diameter: CGFloat
    let centers: [CGPoint]

    init?(source: CGRect, bounds: CGRect, count: Int, diameter: CGFloat, gap: CGFloat) {
        guard count > 0, diameter > 0 else { return nil }
        let intervals = CGFloat(count - 1)
        let freeWidth = bounds.width - CGFloat(count) * diameter
        guard freeWidth >= intervals * gap else { return nil }

        let spacing = min(3 * gap, freeWidth / max(1, intervals))
        let step = diameter + spacing
        let halfSpan = intervals * step / 2
        let radius = diameter / 2
        let inset = halfSpan + radius
        let centerX = min(max(source.midX, bounds.minX + inset), bounds.maxX - inset)
        let rise = count > 2 ? diameter * 0.42 : 0
        let height = diameter + rise + 2 * gap
        let opensUp = source.minY - bounds.minY >= height
        guard opensUp || bounds.maxY - source.maxY >= height else { return nil }

        let edge = opensUp ? source.minY : source.maxY
        let direction: CGFloat = opensUp ? -1 : 1
        self.source = source
        self.diameter = diameter
        centers = (0..<count).map { index in
            let offset = CGFloat(index) * step - halfSpan
            let progress = halfSpan > 0 ? offset / halfSpan : 0
            let lift = rise * (1 - progress * progress)
            return CGPoint(x: centerX + offset, y: edge + direction * (radius + 2 * gap + lift))
        }
    }

    func index(at point: CGPoint) -> Int? {
        centers.firstIndex { center in
            hypot(point.x - center.x, point.y - center.y) <= diameter / 2
        }
    }
}

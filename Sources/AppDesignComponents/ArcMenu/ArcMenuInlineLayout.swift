import Foundation

/// Placement and drag hit testing share the same equal-width cells.
struct ArcMenuInlineLayout {
    let source: CGRect
    let frame: CGRect
    let count: Int
    let cellWidth: CGFloat

    init?(source: CGRect, bounds: CGRect, count: Int, labelSize: CGSize) {
        guard (2...3).contains(count), source.width > 0, source.height > 0 else { return nil }
        let frame = source.insetBy(dx: -8, dy: -6)
        let cellWidth = frame.width / CGFloat(count)
        guard bounds.contains(frame),
              cellWidth >= max(44, labelSize.width + 10),
              frame.height >= max(44, labelSize.height + 8) else { return nil }
        self.source = source
        self.frame = frame
        self.count = count
        self.cellWidth = cellWidth
    }

    func index(at point: CGPoint) -> Int? {
        guard CGRect(origin: .zero, size: frame.size).contains(point) else { return nil }
        return min(count - 1, Int(point.x / cellWidth))
    }

    func centerX(for index: Int) -> CGFloat {
        (CGFloat(index) + 0.5) * cellWidth
    }

    func highlightX(at x: CGFloat) -> CGFloat {
        min(max(centerX(for: 0), x), centerX(for: count - 1))
    }
}

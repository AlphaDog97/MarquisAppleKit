import Foundation

/// Inline expansion stays centered on the button. Only the overlay grows.
struct ArcMenuInlineLayout {
    let source: CGRect
    let frame: CGRect

    init?(source: CGRect, bounds: CGRect, labelSize: CGSize) {
        let frame = source.insetBy(dx: -8, dy: -6)
        guard source.width > 0, source.height > 0, bounds.contains(frame),
              frame.width / 2 >= max(44, labelSize.width + 10),
              frame.height >= max(44, labelSize.height + 8) else { return nil }
        self.source = source
        self.frame = frame
    }

    /// Gesture positions are local to the bar, in the same order as its two buttons.
    func index(at point: CGPoint) -> Int? {
        guard CGRect(origin: .zero, size: frame.size).contains(point) else { return nil }
        return point.x < frame.width / 2 ? 0 : 1
    }
}

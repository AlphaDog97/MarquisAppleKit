import Foundation

/// Keep the menu next to the trigger and within the host's usable bounds.
struct ArcMenuPlacement {
    let region: CGRect
    let opensUp: Bool
    let originX: CGFloat

    init(source: CGRect, bounds: CGRect, width: CGFloat, estimatedHeight: CGFloat, gap: CGFloat) {
        let width = min(width, bounds.width)
        let x = min(max(source.midX - width / 2, bounds.minX), bounds.maxX - width)
        let above = max(0, min(bounds.maxY, source.minY - gap) - bounds.minY)
        let below = max(0, bounds.maxY - max(bounds.minY, source.maxY + gap))
        opensUp = below < estimatedHeight && above > below
        let height = opensUp ? above : below
        region = CGRect(x: x, y: opensUp ? bounds.minY : bounds.maxY - height,
                        width: width, height: height)
        originX = width > 0 ? min(1, max(0, (source.midX - x) / width)) : 0.5
    }
}

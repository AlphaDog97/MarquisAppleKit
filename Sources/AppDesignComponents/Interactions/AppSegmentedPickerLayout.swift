import SwiftUI

/// Measure the widest label before assigning equal widths. A single set of buttons
/// keeps focus and the selection indicator intact when the arrangement changes.
struct AppSegmentedPickerLayout: Layout {
    let accessibilitySize: Bool
    private let spacing: CGFloat = 4

    init(accessibilitySize: Bool) {
        self.accessibilitySize = accessibilitySize
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        measure(width: proposal.width, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let layout = measure(width: bounds.width, subviews: subviews)
        let item = ProposedViewSize(layout.itemSize)
        let stride = (layout.vertical ? layout.itemSize.height : layout.itemSize.width) + spacing
        for (index, view) in subviews.enumerated() {
            let offset = CGFloat(index) * stride
            let point = CGPoint(
                x: bounds.minX + (layout.vertical ? 0 : offset),
                y: bounds.minY + (layout.vertical ? offset : 0)
            )
            view.place(at: point, anchor: .topLeading, proposal: item)
        }
    }

    struct Measurements {
        let size: CGSize
        let itemSize: CGSize
        let vertical: Bool
    }

    private func measure(width: CGFloat?, subviews: Subviews) -> Measurements {
        let widest = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        return dimensions(width: width, count: subviews.count, widest: widest) { itemWidth in
            let proposal = ProposedViewSize(width: itemWidth, height: nil)
            return subviews.map { $0.sizeThatFits(proposal).height }.max() ?? 0
        }
    }

    func dimensions(width: CGFloat?, count: Int, widest: CGFloat, height: (CGFloat) -> CGFloat) -> Measurements {
        guard count > 0 else { return Measurements(size: .zero, itemSize: .zero, vertical: false) }
        let gaps = CGFloat(count - 1) * spacing
        let rowWidth = widest * CGFloat(count) + gaps
        let idealWidth = accessibilitySize ? widest : rowWidth
        let available = width.flatMap { $0.isFinite ? max(0, $0) : nil } ?? idealWidth
        let vertical = accessibilitySize || available < rowWidth
        let itemWidth = vertical ? available : (available - gaps) / CGFloat(count)
        let itemHeight = height(itemWidth)
        let totalHeight = vertical ? itemHeight * CGFloat(count) + gaps : itemHeight
        return Measurements(
            size: CGSize(width: available, height: totalHeight),
            itemSize: CGSize(width: itemWidth, height: itemHeight),
            vertical: vertical
        )
    }
}

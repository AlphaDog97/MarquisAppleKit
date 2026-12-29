import SwiftUI

/// All coordinates are measured from the leading edge, in the same space as the track and labels.
struct MilestoneTrackLayout {
    private let inset: CGFloat
    let span: CGFloat
    private let nodePositions: [Double]
    let scale: CGFloat

    init(width: CGFloat, nodePositions: [Double], alignedToColumns: Bool, endpointInset: CGFloat = 10) {
        self.nodePositions = nodePositions
        inset = alignedToColumns ? width / CGFloat(2 * nodePositions.count) : min(endpointInset, width / 2)
        span = width - 2 * inset
        scale = min(1, span / CGFloat(nodePositions.count - 1) / 56)
    }

    /// Maps the native timer's fraction directly to the physical track between the endpoints.
    func x(at fraction: Double) -> CGFloat {
        inset + span * fraction
    }

    func nodeX(_ index: Int) -> CGFloat {
        x(at: nodePositions[index])
    }

    func markerX(at position: Double) -> CGFloat {
        // Only the outer two intervals reserve space for the endpoint rings.
        let first = nodePositions[1]
        let last = nodePositions[nodePositions.count - 2]
        let leading = position < first ? 1 - position / first : 0
        let trailing = position > last ? (position - last) / (1 - last) : 0
        let clearance = 22 * scale
        let x = position * span + (leading - trailing) * clearance
        return inset + min(span - clearance, max(clearance, x))
    }
}

/// Spread crowded labels without moving the times they describe.
struct MilestoneLabelLayout: Layout {
    let nodePositions: [Double]
    let minimumWidth: CGFloat

    struct Columns {
        let nodes: [CGFloat]
        let centers: [CGFloat]
        let width: CGFloat
        let guideHeight: CGFloat
    }

    func columns(width: CGFloat) -> Columns {
        let track = MilestoneTrackLayout(width: width, nodePositions: nodePositions, alignedToColumns: true)
        let nodes = nodePositions.indices.map(track.nodeX)
        let average = width / CGFloat(nodes.count)
        let shortest = zip(nodes, nodes.dropFirst()).reduce(average) { min($0, $1.1 - $1.0) }
        let column = min(average, max(shortest, minimumWidth * 1.25))
        var lower = column / 2
        var displacement: CGFloat = 0
        let centers = nodes.indices.map { index in
            // Leave enough room on the trailing side for every remaining label.
            let upper = width - (CGFloat(nodes.count - index) - 0.5) * column
            let x = min(upper, max(lower, nodes[index]))
            lower = x + column
            displacement = max(displacement, abs(x - nodes[index]))
            return x
        }
        let guideHeight = displacement > 0.5 ? min(36, 10 + displacement * 0.3) : 0
        return Columns(nodes: nodes, centers: centers, width: column, guideHeight: guideHeight)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let minimum = minimumWidth * CGFloat(subviews.count)
        let proposed = proposal.width ?? minimum
        let width = proposed.isFinite ? max(minimum, proposed) : minimum
        let columns = columns(width: width)
        let item = ProposedViewSize(width: columns.width, height: nil)
        let height = subviews.reduce(CGFloat.zero) { max($0, $1.sizeThatFits(item).height) }
        return CGSize(width: width, height: columns.guideHeight + height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let columns = columns(width: bounds.width)
        let item = ProposedViewSize(width: columns.width, height: nil)
        for (index, view) in subviews.enumerated() {
            let origin = CGPoint(x: bounds.minX + columns.centers[index], y: bounds.minY + columns.guideHeight)
            view.place(at: origin, anchor: .top, proposal: item)
        }
    }

    func guides(width: CGFloat) -> Path {
        let columns = columns(width: width)
        var path = Path()
        guard columns.guideHeight > 0 else { return path }
        let height = columns.guideHeight - 4
        for (node, center) in zip(columns.nodes, columns.centers) {
            path.move(to: CGPoint(x: node, y: 0))
            path.addCurve(to: CGPoint(x: center, y: height),
                          control1: CGPoint(x: node, y: height / 2),
                          control2: CGPoint(x: center, y: height / 2))
        }
        return path
    }
}

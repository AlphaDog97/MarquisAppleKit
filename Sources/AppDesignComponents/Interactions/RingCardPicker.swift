import AppCore
import AppDesignTokens
import SwiftUI

/// An orbit of overlapping cards. The selected card faces forward, and the ends wrap.
/// A nil or missing selection displays the first card at the front without selecting it.
public struct RingCardPicker<Item: Identifiable, Card: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.layoutDirection) private var layoutDirection
    @Binding private var selection: Item.ID?
    @GestureState private var dragTranslation: CGFloat?
    @State private var settledPosition: CGFloat

    private let items: [Item]
    private let accessibilityLabel: Text
    private let emptySelectionLabel: Text
    private let optionLabel: (Item) -> Text
    private let cardWidthFraction: CGFloat?
    private let card: (Item) -> Card

    public init(
        _ items: [Item],
        selection: Binding<Item.ID?>,
        accessibilityLabel: Text,
        emptySelectionLabel: Text = Text("No selection"),
        optionLabel: @escaping (Item) -> Text,
        cardWidthFraction: CGFloat? = nil,
        @ViewBuilder card: @escaping (Item) -> Card
    ) {
        self.items = items
        _selection = selection
        _settledPosition = State(initialValue: CGFloat(items.firstIndex { $0.id == selection.wrappedValue } ?? 0))
        self.accessibilityLabel = accessibilityLabel
        self.emptySelectionLabel = emptySelectionLabel
        self.optionLabel = optionLabel
        if let cardWidthFraction {
            precondition(cardWidthFraction > 0 && cardWidthFraction <= 1)
        }
        self.cardWidthFraction = cardWidthFraction
        self.card = card
    }

    public var body: some View {
        Group {
            if !items.isEmpty {
                orbit
                    .contentShape(Rectangle())
                    .simultaneousGesture(dragGesture, including: isEnabled && items.count > 1 ? .all : .subviews)
                    .opacity(isEnabled ? 1 : 0.55)
                    .animation(reduceMotion ? nil : AppMotion.spring, value: settledPosition)
                    .animation(reduceMotion ? nil : AppMotion.spring, value: dragTranslation == nil)
                    .focusable(isEnabled, interactions: .activate)
                    .onKeyPress(.leftArrow) { adjust(by: -Int(direction)) }
                    .onKeyPress(.rightArrow) { adjust(by: Int(direction)) }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(accessibilityLabel)
                    .accessibilityValue(selectedIndex.map { optionLabel(items[$0]) } ?? emptySelectionLabel)
                    .accessibilityAdjustableAction { adjustment in
                        switch adjustment {
                        case .increment: adjust(by: 1)
                        case .decrement: adjust(by: -1)
                        @unknown default: break
                        }
                    }
            }
        }
        .onChange(of: selection) { _, _ in synchronizeSelection() }
        .onChange(of: items.map(\.id)) { _, _ in synchronizeSelection() }
    }

    private var orbit: some View {
        RingOrbit(
            position: position(for: dragTranslation ?? 0),
            items: items,
            direction: direction,
            cardWidthFraction: cardWidthFraction ?? (dynamicTypeSize.isAccessibilitySize ? 0.78 : 0.64)
        ) { item in
            guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
            select(at: nearestPosition(for: index))
        } card: { item in
            card(item)
        }
    }

    private var selectedIndex: Int? {
        items.firstIndex { $0.id == selection }
    }

    private var direction: CGFloat { layoutDirection == .leftToRight ? 1 : -1 }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 10, coordinateSpace: .global)
            .updating($dragTranslation) { value, translation, _ in
                if abs(value.translation.width) > abs(value.translation.height) {
                    translation = value.translation.width
                }
            }
            .onEnded { value in
                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                select(at: position(for: value.translation.width))
            }
    }

    private func position(for translation: CGFloat) -> CGFloat {
        settledPosition - direction * translation / 100
    }

    private func nearestPosition(for index: Int) -> CGFloat {
        let index = CGFloat(index)
        let cycle = CGFloat(items.count)
        return index + ((settledPosition - index) / cycle).rounded() * cycle
    }

    private func synchronizeSelection() {
        guard !items.isEmpty else { return }
        settledPosition = nearestPosition(for: selectedIndex ?? 0)
    }

    @discardableResult
    private func adjust(by step: Int) -> KeyPress.Result {
        let index = selectedIndex
        guard isEnabled, !items.isEmpty, items.count > 1 || index == nil else { return .ignored }
        select(at: index == nil ? nearestPosition(for: 0) : settledPosition + CGFloat(step))
        return .handled
    }

    private func select(at position: CGFloat) {
        guard isEnabled, !items.isEmpty else { return }
        let position = position.rounded()
        let index = wrappedRingIndex(Int(position), count: items.count)
        settledPosition = position
        let id = items[index].id
        if selection != id {
            selection = id
            HapticFeedback.selection()
        }
    }
}

private func wrappedRingIndex(_ index: Int, count: Int) -> Int {
    let remainder = index % count
    return remainder >= 0 ? remainder : remainder + count
}

private struct RingOrbit<Item: Identifiable, Card: View>: View, Animatable {
    nonisolated var position: CGFloat
    let items: [Item]
    let direction: CGFloat
    let cardWidthFraction: CGFloat
    let onSelect: (Item) -> Void
    @ViewBuilder let card: (Item) -> Card

    nonisolated var animatableData: CGFloat {
        get { position }
        set { position = newValue }
    }

    var body: some View {
        RingLayout(cardWidthFraction: cardWidthFraction) {
            ForEach(rows) { row in
                let angle = (CGFloat(row.position) - position) * 2 * .pi / CGFloat(slotCount)
                let depth = (cos(angle) + 1) / 2
                let side = direction * sin(angle)

                Button {
                    onSelect(row.item)
                } label: {
                    card(row.item)
                        .frame(maxWidth: .infinity)
                        .contentShape(.rect(cornerRadius: AppRadius.large))
                }
                .buttonStyle(.plain)
                .scaleEffect(0.64 + 0.36 * depth)
                .rotation3DEffect(.degrees(Double(-side * 26)), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
                .opacity(0.65 + 0.35 * depth)
                .zIndex(Double(depth))
                .layoutValue(key: RingPlacementKey.self, value: RingPlacement(side: side, depth: depth))
            }
        }
    }

    private var slotCount: Int { min(items.count, 7) }

    private var rows: [Row] {
        let start = Int(position.rounded()) - slotCount / 2
        return (start..<(start + slotCount)).map { position in
            Row(position: position, item: items[wrappedRingIndex(position, count: items.count)])
        }
    }

    private struct Row: Identifiable {
        let position: Int
        let item: Item
        var id: Item.ID { item.id }
    }
}

private struct RingPlacement: Sendable {
    let side: CGFloat
    let depth: CGFloat
}

private struct RingPlacementKey: LayoutValueKey {
    static let defaultValue = RingPlacement(side: 0, depth: 1)
}

private struct RingLayout: Layout {
    let cardWidthFraction: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions(by: CGSize(width: 320, height: 0)).width
        let cardProposal = ProposedViewSize(width: width * cardWidthFraction, height: nil)
        let cardHeight = subviews.map { $0.sizeThatFits(cardProposal).height }.max() ?? 0
        return CGSize(width: width, height: cardHeight + lift(for: width))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let lift = lift(for: bounds.width)
        let spread = bounds.width * (1 - cardWidthFraction) * 0.72
        let cardProposal = ProposedViewSize(width: bounds.width * cardWidthFraction, height: nil)
        for subview in subviews {
            let placement = subview[RingPlacementKey.self]
            subview.place(
                at: CGPoint(
                    x: bounds.midX + placement.side * spread,
                    y: bounds.midY + (placement.depth - 0.5) * lift
                ),
                anchor: .center,
                proposal: cardProposal
            )
        }
    }

    private func lift(for width: CGFloat) -> CGFloat { min(100, width * 0.30) }
}

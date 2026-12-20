import AppDesignTokens
import SwiftUI

/// A queue of cards with two equivalent ways to choose an action, swiping or pressing a button.
/// Remove or move the first item in `onAction` to bring the next card forward.
public struct SwipeActionStack<Item: Identifiable, Card: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.isEnabled) private var isEnabled
    @GestureState(resetTransaction: Transaction(animation: AppMotion.spring)) private var drag: CGFloat = 0
    @State private var width: CGFloat = 0
    @State private var departure: (id: Item.ID, edge: HorizontalEdge)?

    private let items: [Item]
    private let leadingAction: Text
    private let trailingAction: Text
    private let onAction: (Item, HorizontalEdge) -> Void
    private let visibleCardCount: Int
    private let allowsSwipe: Bool
    private let card: (Item) -> Card

    public init(
        _ items: [Item],
        leadingAction: Text,
        trailingAction: Text,
        visibleCardCount: Int = 3,
        allowsSwipe: Bool = true,
        onAction: @escaping (Item, HorizontalEdge) -> Void,
        @ViewBuilder card: @escaping (Item) -> Card
    ) {
        precondition((1...6).contains(visibleCardCount))
        self.visibleCardCount = visibleCardCount
        self.allowsSwipe = allowsSwipe
        self.items = items
        self.leadingAction = leadingAction
        self.trailingAction = trailingAction
        self.onAction = onAction
        self.card = card
    }

    public var body: some View {
        if let first = items.first {
            VStack(spacing: AppSpacing.medium) {
                ZStack {
                    ForEach(Array(items.prefix(visibleCardCount).enumerated()), id: \.element.id) { index, item in
                        card(item)
                            .scaleEffect(1 - CGFloat(index) * 0.06)
                            .rotationEffect(.degrees(index == 0 && !reduceMotion ? displacement * 0.065 : 0))
                            .offset(x: index == 0 ? displacement : 0, y: -CGFloat(index) * 9)
                            .opacity(index == 0 ? 1 : 0.4 / Double(index))
                            .zIndex(-Double(index))
                            .allowsHitTesting(index == 0)
                            .accessibilityHidden(index > 0)
                            .transition(reduceMotion ? .opacity : .asymmetric(insertion: .opacity, removal: .move(edge: .leading)))
                    }
                }
                .padding(.top, CGFloat(min(items.count, visibleCardCount) - 1) * 9)
                .contentShape(Rectangle())
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
                .simultaneousGesture(swipe(first), including: isEnabled && allowsSwipe ? .all : .subviews)
                .transaction { if reduceMotion { $0.animation = nil } }

                let actionLayout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: AppSpacing.small))
                    : AnyLayout(HStackLayout(spacing: AppSpacing.small))

                actionLayout {
                    Button { choose(.leading, for: first) } label: {
                        leadingAction.frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                    Button { choose(.trailing, for: first) } label: {
                        trailingAction.frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .buttonBorderShape(.capsule)
                .font(.headline)
            }
            .disabled(departure != nil)
            .onChange(of: first.id) { departure = nil }
            .onDisappear { departure = nil }
        }
    }

    private var displacement: CGFloat {
        guard let departure else { return drag }
        let movesRight = (departure.edge == .trailing) == (layoutDirection == .leftToRight)
        return width * (movesRight ? 1.4 : -1.4)
    }

    private func swipe(_ item: Item) -> some Gesture {
        DragGesture(minimumDistance: 12, coordinateSpace: .global)
            .updating($drag) { value, distance, _ in
                guard departure == nil, abs(value.translation.width) > abs(value.translation.height) else { return }
                distance = value.translation.width
            }
            .onEnded { value in
                if let edge = CardSwipe.edge(for: value.translation, width: width, direction: layoutDirection) {
                    choose(edge, for: item)
                }
            }
    }

    private func choose(_ edge: HorizontalEdge, for item: Item) {
        guard isEnabled, departure == nil else { return }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
            departure = (item.id, edge)
        } completion: {
            guard departure?.id == item.id, departure?.edge == edge else { return }
            departure = nil
            onAction(item, edge)
        }
    }
}

enum CardSwipe {
    static func edge(for translation: CGSize, width: CGFloat, direction: LayoutDirection) -> HorizontalEdge? {
        guard width > 0, abs(translation.width) > max(abs(translation.height), width * 0.28) else { return nil }
        let towardTrailing = (translation.width > 0) == (direction == .leftToRight)
        return towardTrailing ? .trailing : .leading
    }
}

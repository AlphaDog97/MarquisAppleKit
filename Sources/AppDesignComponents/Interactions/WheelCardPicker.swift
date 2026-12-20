import AppCore
import AppDesignTokens
import SwiftUI

/// A vertical wheel of compact cards. Tapping or releasing a drag selects the centered item.
/// A nil or missing ID leaves the first row available without selecting it.
public struct WheelCardPicker<Item: Identifiable, Card: View>: View {
    @Environment(\.appTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.isEnabled) private var isEnabled
    @ScaledMetric(relativeTo: .headline) private var rowHeight: CGFloat = 52
    @GestureState private var dragTranslation: CGFloat?
    @Binding private var selection: Item.ID?

    private let items: [Item]
    private let accessibilityLabel: Text
    private let emptySelectionLabel: Text
    private let optionLabel: (Item) -> Text
    private let card: (Item) -> Card

    public init(
        _ items: [Item],
        selection: Binding<Item.ID?>,
        accessibilityLabel: Text,
        emptySelectionLabel: Text = Text("No selection"),
        optionLabel: @escaping (Item) -> Text,
        rowHeight: CGFloat = 52,
        @ViewBuilder card: @escaping (Item) -> Card
    ) {
        self.items = items
        _selection = selection
        self.accessibilityLabel = accessibilityLabel
        self.emptySelectionLabel = emptySelectionLabel
        self.optionLabel = optionLabel
        precondition(rowHeight.isFinite && rowHeight > 0)
        _rowHeight = ScaledMetric(wrappedValue: rowHeight, relativeTo: .headline)
        self.card = card
    }

    public var body: some View {
        if !items.isEmpty {
            let index = items.firstIndex { $0.id == selection }
            let center = centerIndex(from: index, translation: dragTranslation ?? 0)
            let animation = reduceMotion ? nil : AppMotion.spring

            ZStack {
                ForEach(visibleRows(around: center)) { row in
                    let distance = CGFloat(row.index) - center
                    option(row.item, distance: distance)
                        .offset(y: distance * spacing)
                        .allowsHitTesting(abs(distance) <= CGFloat(neighborCount))
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: CGFloat(2 * neighborCount + 1) * spacing)
            .padding(.horizontal, AppSpacing.small)
            .background(theme.surface)
            .clipShape(.rect(cornerRadius: AppRadius.large))
            .contentShape(Rectangle())
            .highPriorityGesture(
                drag(from: index),
                including: isEnabled && items.count > 1 ? .all : .subviews
            )
            .animation(animation, value: selection)
            .animation(animation, value: dragTranslation == nil)
            .opacity(isEnabled ? 1 : 0.55)
            .focusable(isEnabled, interactions: .activate)
            .onKeyPress(.upArrow) { adjust(from: index, by: -1) }
            .onKeyPress(.downArrow) { adjust(from: index, by: 1) }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityValue(index.map { optionLabel(items[$0]) } ?? emptySelectionLabel)
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: adjust(from: index, by: 1)
                case .decrement: adjust(from: index, by: -1)
                @unknown default: break
                }
            }
        }
    }

    private var spacing: CGFloat { max(44, rowHeight) }

    private var neighborCount: Int {
        min(items.count - 1, dynamicTypeSize.isAccessibilitySize ? 1 : 2)
    }

    private func option(_ item: Item, distance: CGFloat) -> some View {
        let depth = abs(distance)
        let isSelected = item.id == selection

        return Button {
            select(item)
        } label: {
            card(item)
                .padding(.horizontal, AppSpacing.small)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .background {
                    if isSelected {
                        RoundedRectangle(cornerRadius: AppRadius.medium)
                            .fill(theme.background)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(height: spacing)
        .scaleEffect(reduceMotion ? 1 : 1 - 0.055 * depth)
        .opacity(max(0, 1 - Double(depth) * 0.35))
    }

    private func centerIndex(from index: Int?, translation: CGFloat) -> CGFloat {
        let position = CGFloat(index ?? 0) - translation / spacing
        return min(max(0, position), CGFloat(items.count - 1))
    }

    private func drag(from index: Int?) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .updating($dragTranslation) { value, translation, _ in
                if abs(value.translation.height) > abs(value.translation.width) {
                    translation = value.translation.height
                }
            }
            .onEnded { value in
                guard abs(value.translation.height) > abs(value.translation.width) else { return }
                let center = centerIndex(from: index, translation: value.translation.height)
                select(items[Int(center.rounded())])
            }
    }

    @discardableResult
    private func adjust(from index: Int?, by step: Int) -> KeyPress.Result {
        let next = index.map { $0 + step } ?? 0
        guard isEnabled, items.indices.contains(next) else { return .ignored }
        select(items[next])
        return .handled
    }

    private func select(_ item: Item) {
        guard isEnabled, item.id != selection else { return }
        selection = item.id
        HapticFeedback.selection()
    }

    private func visibleRows(around center: CGFloat) -> [Row] {
        let lower = max(0, Int(center.rounded(.down)) - neighborCount)
        let upper = min(items.count, Int(center.rounded(.up)) + neighborCount + 1)
        return (lower..<upper).map { Row(index: $0, item: items[$0]) }
    }

    private struct Row: Identifiable {
        let index: Int
        let item: Item

        var id: Item.ID { item.id }
    }
}

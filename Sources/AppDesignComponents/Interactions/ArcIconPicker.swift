import AppCore
import AppDesignTokens
import SwiftUI

/// A vertical icon wheel with a fixed selection marker. Items follow their array order.
public struct ArcIconPicker<Item: Identifiable, Icon: View>: View {
    @Environment(\.appTheme) private var theme
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding private var selection: Item.ID
    @GestureState private var dragTranslation: CGFloat?

    private let items: [Item]
    private let accessibilityLabel: Text
    private let emptySelectionLabel: Text
    private let optionLabel: (Item) -> Text
    private let icon: (Item) -> Icon

    private let tint: Color?
    private let requiresLongPressToDrag: Bool
    private let width: CGFloat = 86
    private let rowSpacing: CGFloat = 48
    private let tickSpacing: CGFloat = 8
    private let hitSize: CGFloat = 44
    private let radius: CGFloat = 124

    public init(
        items: [Item],
        selection: Binding<Item.ID>,
        accessibilityLabel: Text,
        emptySelectionLabel: Text = Text("No selection"),
        optionLabel: @escaping (Item) -> Text,
        tint: Color? = nil,
        requiresLongPressToDrag: Bool = false,
        @ViewBuilder icon: @escaping (Item) -> Icon
    ) {
        self.items = items
        _selection = selection
        self.accessibilityLabel = accessibilityLabel
        self.emptySelectionLabel = emptySelectionLabel
        self.optionLabel = optionLabel
        self.icon = icon
        self.tint = tint
        self.requiresLongPressToDrag = requiresLongPressToDrag
    }

    public var body: some View {
        let center = centerIndex(for: dragTranslation ?? 0)
        let animation = reduceMotion ? nil : AppMotion.spring

        let picker = ZStack {
            if !items.isEmpty {
                tickMarks
                    .mask { Rectangle().padding(tickInsets(around: center)) }

                ForEach(visibleRows(around: center)) { row in
                    let displacement = (CGFloat(row.index) - center) * rowSpacing

                    option(row)
                        .position(
                            x: xFromLeading(34 + curveOffset(at: displacement)),
                            y: height / 2 + displacement
                        )
                        .allowsHitTesting(abs(displacement) <= (height - hitSize) / 2)
                        .transition(.identity)
                }
            }
        }
        .frame(width: width, height: height)
        .clipped()
        .contentShape(Rectangle())

        attachDragGesture(to: picker)
            .opacity(isEnabled ? 1 : 0.55)
            .animation(animation, value: selection)
            .animation(animation, value: dragTranslation == nil)
            .focusable(isEnabled && items.count > 1, interactions: .activate)
            .onKeyPress(.upArrow) { adjust(by: -1) ? .handled : .ignored }
            .onKeyPress(.downArrow) { adjust(by: 1) ? .handled : .ignored }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityValue(selectedIndex.map { optionLabel(items[$0]) } ?? emptySelectionLabel)
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: _ = adjust(by: 1)
                case .decrement: _ = adjust(by: -1)
                @unknown default: break
                }
            }
            .accessibilityHidden(items.isEmpty)
    }

    private var height: CGFloat { rowSpacing * 3 }

    private var selectedIndex: Int? {
        items.firstIndex { $0.id == selection }
    }

    func tickInsets(around center: CGFloat) -> EdgeInsets {
        // Trim one row at each endpoint, cutting halfway between ticks.
        func inset(rows: CGFloat) -> CGFloat {
            tickSpacing / 2 + max(0, 1 - rows) * rowSpacing
        }

        return EdgeInsets(
            top: inset(rows: center), leading: 0,
            bottom: inset(rows: CGFloat(items.count - 1) - center), trailing: 0
        )
    }

    private var tickMarks: some View {
        Canvas { context, size in
            for index in -8...8 {
                let isCenter = index == 0
                let length: CGFloat = isCenter ? 11 : (index.isMultiple(of: 2) ? 5 : 3)
                let dy = CGFloat(index) * tickSpacing
                let leading = 3 + curveOffset(at: dy)

                var tick = Path()
                tick.move(to: CGPoint(x: xFromLeading(leading), y: size.height / 2 + dy))
                tick.addLine(to: CGPoint(x: xFromLeading(leading + length), y: size.height / 2 + dy))
                context.stroke(
                    tick,
                    with: .color(isCenter ? theme.textPrimary : theme.textSecondary.opacity(0.55)),
                    style: StrokeStyle(lineWidth: isCenter ? 2 : 1, lineCap: .round)
                )
            }
        }
        .allowsHitTesting(false)
    }

    private func option(_ row: Row) -> some View {
        let isSelected = selection == row.id
        let accent = tint ?? theme.primary

        return Button {
            select(row.index)
        } label: {
            icon(row.item)
                .font(.system(size: 19, weight: isSelected ? .semibold : .medium))
                .foregroundStyle(isSelected ? accent : theme.textSecondary)
                .saturation(isSelected ? 1 : 0)
                .frame(width: 36, height: 36)
                .background(accent.opacity(isSelected ? 0.14 : 0), in: Circle())
                .frame(width: hitSize, height: hitSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func attachDragGesture<Content: View>(to picker: Content) -> some View {
        if requiresLongPressToDrag {
            // The held drag must not take precedence over the icon buttons.
            // Movement before the hold completes still belongs to the scroll view.
            picker.simultaneousGesture(
                dragGesture,
                including: isEnabled && items.count > 1 ? .all : .subviews
            )
        } else {
            picker.highPriorityGesture(
                dragGesture,
                including: isEnabled && items.count > 1 ? .all : .none
            )
        }
    }

    private var dragGesture: some Gesture {
        dragDistance
            .updating($dragTranslation) { distance, translation, _ in
                translation = distance
            }
            .onEnded { distance in
                guard let distance else { return }
                select(Int(centerIndex(for: distance).rounded()))
            }
    }

    private var dragDistance: AnyGesture<CGFloat?> {
        let drag = DragGesture(minimumDistance: requiresLongPressToDrag ? 6 : 8)
        guard requiresLongPressToDrag else {
            return AnyGesture(drag.map { Optional($0.translation.height) })
        }

        // Let the enclosing ScrollView win if the finger moves before the hold completes.
        let heldDrag = LongPressGesture(minimumDuration: 0.2, maximumDistance: 8)
            .sequenced(before: drag)
            .map { phase -> CGFloat? in
                guard case let .second(true, value) = phase else { return nil }
                return value?.translation.height
            }
        return AnyGesture(heldDrag)
    }

    private func centerIndex(for translation: CGFloat) -> CGFloat {
        let sensitivity: CGFloat = requiresLongPressToDrag ? 1.15 : 1
        let center = CGFloat(selectedIndex ?? 0) - translation * sensitivity / rowSpacing
        return min(max(0, center), CGFloat(max(0, items.count - 1)))
    }

    private func visibleRows(around center: CGFloat) -> [Row] {
        // Keep an extra row past the clipped edges for entry and exit during a snap.
        let lower = max(0, Int(center.rounded(.down)) - 2)
        let upper = min(items.count, Int(center.rounded(.up)) + 3)
        return (lower..<upper).map { Row(index: $0, item: items[$0]) }
    }

    private func curveOffset(at displacement: CGFloat) -> CGFloat {
        let y = min(abs(displacement), height / 2)
        return radius - sqrt(radius * radius - y * y)
    }

    private func xFromLeading(_ x: CGFloat) -> CGFloat {
        layoutDirection == .leftToRight ? x : width - x
    }

    @discardableResult
    private func select(_ index: Int) -> Bool {
        guard isEnabled, items.indices.contains(index), items[index].id != selection else { return false }
        selection = items[index].id
        HapticFeedback.selection()
        return true
    }

    private func adjust(by step: Int) -> Bool {
        guard let selectedIndex else { return select(0) }
        return select(selectedIndex + step)
    }

    private struct Row: Identifiable {
        let index: Int
        let item: Item

        var id: Item.ID { item.id }
    }
}

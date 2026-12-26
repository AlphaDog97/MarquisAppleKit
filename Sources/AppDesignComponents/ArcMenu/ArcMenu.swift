import SwiftUI

public enum ArcMenuStyle: Sendable, Hashable {
    /// Full-width rows selected by tapping.
    case list
    /// Compact circular actions. Use a Label with a short title and an icon.
    case fan
    /// Two or three actions in place of the button. A narrow triple can open as a fan.
    case inline
    /// Prefer inline for two or three actions, a fan for larger groups, then rows.
    case adaptive
}

/// Place an arcMenuContainer outside the surrounding list or scroll view.
public struct ArcMenu<Item: Identifiable, Trigger: View, Row: View>: View {
    private let items: [Item]
    private let style: ArcMenuStyle
    private let onSelect: (Item) -> Void
    private let trigger: (@escaping () -> Void) -> Trigger
    private let row: (Item) -> Row

    @State private var isPresented = false
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.dynamicTypeSize) private var typeSize

    public init(
        _ items: [Item],
        style: ArcMenuStyle = .list,
        onSelect: @escaping (Item) -> Void,
        @ViewBuilder trigger: @escaping (@escaping () -> Void) -> Trigger,
        @ViewBuilder row: @escaping (Item) -> Row
    ) {
        self.items = items
        self.style = style
        self.onSelect = onSelect
        self.trigger = trigger
        self.row = row
    }

    private var available: Bool { isEnabled && !items.isEmpty }

    public var body: some View {
        trigger { isPresented = available }
            .disabled(items.isEmpty)
            .backgroundPreferenceValue(ArcMenuAnchorKey.self) { anchor in
                if isPresented && available {
                    presentation(at: anchor)
                }
            }
            .onChange(of: available) { _, available in
                if !available { close() }
            }
            .onDisappear { close() }
    }

    @ViewBuilder
    private func presentation(at anchor: Anchor<CGRect>?) -> some View {
        let layouts = ArcMenuLayouts(style: typeSize.isAccessibilitySize ? .list : style, count: items.count)
        if layouts.needsMeasurement {
            // The fan uses a different font and insets. Measure both candidates at their natural sizes.
            Color.clear
                .overlay {
                    if layouts.inline {
                        ArcMenuLabelMeasure(items: items, style: .inline, row: row)
                    }
                    if layouts.fan {
                        ArcMenuLabelMeasure(items: items, style: .fan, row: row)
                    }
                }
                .backgroundPreferenceValue(ArcMenuLabelSizeKey.self) { sizes in
                    if layouts.hasMeasurements(sizes) {
                        request(at: anchor, layouts: layouts, sizes: sizes)
                    }
                }
                .allowsHitTesting(false)
        } else {
            request(at: anchor, layouts: layouts, sizes: [:])
        }
    }

    private func request(at anchor: Anchor<CGRect>?, layouts: ArcMenuLayouts, sizes: [ArcMenuStyle: CGSize]) -> some View {
        let count = items.count
        let dismiss: @MainActor () -> Void = close
        let rows: @MainActor () -> AnyView = {
            AnyView(ArcMenuRows(items: items, onSelect: select, row: row))
        }
        let fan: @MainActor (ArcMenuFanLayout) -> AnyView = { layout in
            AnyView(ArcMenuFan(items: items, layout: layout, onSelect: select, dismiss: close, row: row))
        }
        let inline: @MainActor (ArcMenuInlineLayout) -> AnyView = { layout in
            AnyView(ArcMenuInline(items: items, layout: layout, onSelect: select, dismiss: close, row: row))
        }
        return Color.clear
            .allowsHitTesting(false)
            .anchorPreference(key: ArcMenuRequestKey.self, value: .bounds) { bounds in
                ArcMenuRequest(source: anchor ?? bounds, count: count, labelSizes: sizes,
                               dismiss: dismiss, rows: rows, fan: layouts.fan ? fan : nil,
                               inline: layouts.inline ? inline : nil)
            }
    }

    private func close() {
        isPresented = false
    }

    private func select(_ item: Item) {
        guard isPresented, available else { return }
        close()
        onSelect(item)
    }
}

private enum ArcMenuAnchorKey: PreferenceKey {
    static var defaultValue: Anchor<CGRect>? { nil }

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = nextValue() ?? value
    }
}

public extension View {
    /// Use a specific part of a larger tap target, such as a capsule inside a card.
    func arcMenuAnchor() -> some View {
        anchorPreference(key: ArcMenuAnchorKey.self, value: .bounds) { $0 }
    }
}

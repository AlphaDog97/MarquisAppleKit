import SwiftUI

/// A tap-only action menu. Place an arcMenuContainer outside the surrounding list or scroll view.
public struct ArcMenu<Item: Identifiable, Trigger: View, Row: View>: View {
    private let items: [Item]
    private let onSelect: (Item) -> Void
    private let trigger: (@escaping () -> Void) -> Trigger
    private let row: (Item) -> Row

    @State private var isPresented = false
    @Environment(\.isEnabled) private var isEnabled

    public init(
        _ items: [Item],
        onSelect: @escaping (Item) -> Void,
        @ViewBuilder trigger: @escaping (@escaping () -> Void) -> Trigger,
        @ViewBuilder row: @escaping (Item) -> Row
    ) {
        self.items = items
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

    private func presentation(at anchor: Anchor<CGRect>?) -> some View {
        let count = items.count
        let dismiss: @MainActor () -> Void = close
        let rows: @MainActor () -> AnyView = {
            AnyView(ArcMenuRows(items: items, onSelect: select, row: row))
        }
        return Color.clear
            .allowsHitTesting(false)
            .anchorPreference(key: ArcMenuRequestKey.self, value: .bounds) { bounds in
                ArcMenuRequest(source: anchor ?? bounds, count: count, dismiss: dismiss, rows: rows)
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

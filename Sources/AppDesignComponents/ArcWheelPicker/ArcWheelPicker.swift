import SwiftUI

/// A compact selection that expands in place to show up to five rows.
/// Supply unique IDs and a selection from the collection. Empty input renders no control.
public struct ArcWheelPicker<Item: Identifiable, Row: View>: View {
    private let items: [Item]
    private let row: (Item) -> Row
    private let selection: Binding<Item.ID>
    private var externalExpansion: Binding<Bool>?
    @State private var localExpansion: Bool

    public init(
        _ items: [Item],
        selection: Binding<Item.ID>,
        initiallyExpanded: Bool = false,
        @ViewBuilder row: @escaping (Item) -> Row
    ) {
        self.items = items
        self.selection = selection
        self._localExpansion = State(initialValue: initiallyExpanded)
        self.row = row
    }

    /// Share expansion with a parent that coordinates this wheel with other controls.
    public init(
        _ items: [Item],
        selection: Binding<Item.ID>,
        isExpanded: Binding<Bool>,
        @ViewBuilder row: @escaping (Item) -> Row
    ) {
        self.init(items, selection: selection, row: row)
        self.externalExpansion = isExpanded
    }

    public var body: some View {
        ArcWheelControl(
            items: items, row: row, selection: selection,
            expanded: externalExpansion ?? $localExpansion
        )
    }
}

private struct ArcWheelControl<Item: Identifiable, Row: View>: View {
    let items: [Item]
    let row: (Item) -> Row
    @Binding var selection: Item.ID
    @Binding var expanded: Bool
    @State private var translation: CGFloat = 0
    @GestureState private var dragging = false
    @State private var pendingClose = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @ScaledMetric(relativeTo: .body) private var stride: CGFloat = 52

    private var motion: Animation? {
        reduceMotion ? nil : .spring(duration: 0.38, bounce: 0.08)
    }

    var body: some View {
        if !items.isEmpty {
            let index = items.firstIndex { $0.id == selection } ?? 0
            ArcWheelTrack(position: CGFloat(index) - translation / stride, count: items.count) { layout in
                wheel(selected: index, layout: layout)
            }
            .frame(height: expanded ? ArcWheelLayout.expandedHeight(count: items.count, stride: stride) : stride)
            .background(scheme == .dark ? Color(white: 0.14) : Color.white)
            .clipShape(RoundedRectangle(cornerRadius: expanded ? 24 : 14, style: .continuous))
            .contentShape(Rectangle())
            .shadow(color: .black.opacity(0.09), radius: expanded ? 16 : 6, y: expanded ? 9 : 3)
            .simultaneousGesture(drag(from: index), including: expanded ? .all : .subviews)
            .onChange(of: dragging) { _, active in
                if !active && translation != 0 {
                    withAnimation(motion) { translation = 0 }
                }
            }
            .padding(.horizontal, expanded ? 0 : 34)
            .accessibilityElement(children: .contain)
        }
    }

    private func wheel(selected index: Int, layout: ArcWheelLayout) -> some View {
        ZStack(alignment: .leading) {
            Button {
                choose(index, current: true)
            } label: {
                AppIcon(systemName: "arrowtriangle.right.fill", size: 14)
                    .font(.caption2)
                    .frame(width: 44, height: stride)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(pendingClose || dragging)
            .accessibilityHidden(true)

            ArcWheelTicks(layout: layout, stride: stride)
                .padding(.leading, 47)
                .opacity(expanded ? 0.45 : 0)

            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.primary.opacity(expanded ? 0.075 : 0))
                    .frame(height: stride * 0.88)
                ForEach(layout.rowIndices, id: \.self) { i in
                    option(i, selected: index, layout: layout)
                }
            }
            .padding(.leading, expanded ? 68 : 34)
            .padding(.trailing, 14)
        }
        .offset(y: expanded ? layout.markerOffset * stride : 0)
    }

    private func option(_ i: Int, selected: Int, layout: ArcWheelLayout) -> some View {
        let current = i == selected
        let distance = layout.arcDistance(to: CGFloat(i))
        let depth = min(3, abs(distance))
        let visibility = expanded ? layout.visibility(at: CGFloat(i)) : (current ? 1.0 : 0.0)
        return Button {
            choose(i, current: current)
        } label: {
            row(items[i])
                .font(.body)
                .fontWeight(i == Int(layout.position.rounded()) ? .semibold : .regular)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .frame(height: stride)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .scaleEffect(1 - 0.075 * depth, anchor: .leading)
        .opacity(visibility * max(0, 1 - 0.35 * Double(depth)))
        .offset(x: ArcWheelLayout.inset(distance, stride: stride), y: (CGFloat(i) - layout.position) * stride)
        .allowsHitTesting(visibility >= 0.5 && !pendingClose && !dragging)
        .accessibilityHidden(visibility < 0.5)
        .accessibilityAddTraits(current ? .isSelected : [])
    }

    private func choose(_ i: Int, current: Bool) {
        if current { selection = items[i].id }
        guard expanded, !current else {
            withAnimation(motion) { expanded.toggle() }
            return
        }
        pendingClose = true
        let id = items[i].id
        withAnimation(motion, completionCriteria: .logicallyComplete) {
            selection = id
        } completion: {
            pendingClose = false
            if selection == id {
                withAnimation(motion) { expanded = false }
            }
        }
    }

    private func drag(from index: Int) -> some Gesture {
        DragGesture(minimumDistance: 6)
            .updating($dragging) { _, active, _ in active = true }
            .onChanged { value in
                guard expanded, !pendingClose else { return }
                translation = value.translation.height
            }
            .onEnded { value in
                guard expanded, !pendingClose else { return }
                let target = ArcWheelLayout.target(
                    from: index, translation: value.translation.height,
                    predicted: value.predictedEndTranslation.height,
                    stride: stride, count: items.count
                )
                withAnimation(motion) {
                    translation = 0
                    selection = items[target].id
                }
            }
    }
}

import AppCore
import AppDesignTokens
import SwiftUI

struct ArcMenuInline<Item: Identifiable, Row: View>: View {
    let items: [Item]
    let layout: ArcMenuInlineLayout
    let onSelect: (Item) -> Void
    let dismiss: () -> Void
    let row: (Item) -> Row

    @Environment(\.appTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var focusedIndex: Int?
    @GestureState private var location: CGPoint?
    @State private var revealed = false

    private var highlighted: Int? {
        location.flatMap { layout.index(at: $0) }
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                option(item, index: index)
            }
        }
        .frame(width: layout.frame.width, height: layout.frame.height)
        .background { highlight }
        .background { ArcMenuInlineSurface() }
        .overlay {
            Rectangle()
                .fill(theme.textPrimary.opacity(0.16))
                .frame(width: 1, height: layout.frame.height * 0.55)
                .opacity(highlighted == nil ? 1 : 0)
                .allowsHitTesting(false)
        }
        .environment(\.layoutDirection, .leftToRight)
        .highPriorityGesture(slide)
        .onChange(of: highlighted) { _, index in
            if index != nil { HapticFeedback.selection() }
        }
        .accessibilityElement(children: .contain)
        .onAppear {
            focusedIndex = 0
            revealed = true
        }
    }

    private func option(_ item: Item, index: Int) -> some View {
        Button {
            HapticFeedback.selection()
            onSelect(item)
        } label: {
            row(item)
                .labelStyle(ArcMenuInlineLabelStyle())
                .opacity(reduceMotion || revealed ? 1 : 0)
                .offset(y: reduceMotion || revealed ? 0 : 5)
                .animation(reduceMotion ? nil : AppMotion.quick.delay(0.05 + Double(index) * 0.04), value: revealed)
                .frame(width: layout.frame.width / 2, height: layout.frame.height)
                .contentShape(Rectangle())
        }
        .buttonStyle(ArcMenuInlinePressStyle(
            active: highlighted == index, dragging: location != nil, reduceMotion: reduceMotion, tint: theme.primary
        ))
        .accessibilityFocused($focusedIndex, equals: index)
    }

    @ViewBuilder
    private var highlight: some View {
        if let location, let highlighted {
            let width = layout.frame.width / 2
            let center = min(max(width / 2, location.x), width * 1.5)
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(theme.primary.opacity(0.16))
                .frame(width: width - 6, height: layout.frame.height - 6)
                .position(x: reduceMotion ? (CGFloat(highlighted) + 0.5) * width : center,
                          y: layout.frame.height / 2)
                .allowsHitTesting(false)
        }
    }

    private var slide: some Gesture {
        DragGesture(minimumDistance: 5)
            .updating($location) { value, location, _ in
                location = value.location
            }
            .onEnded { value in
                guard let index = layout.index(at: value.location) else {
                    dismiss()
                    return
                }
                onSelect(items[index])
            }
    }
}

private struct ArcMenuInlinePressStyle: ButtonStyle {
    let active: Bool
    let dragging: Bool
    let reduceMotion: Bool
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed && !dragging
        return configuration.label
            .scaleEffect(!reduceMotion && (active || pressed) ? 1.06 : 1)
            .background {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(tint.opacity(pressed ? 0.16 : 0))
                    .padding(3)
            }
            .animation(reduceMotion ? nil : AppMotion.quick, value: active || pressed)
    }
}

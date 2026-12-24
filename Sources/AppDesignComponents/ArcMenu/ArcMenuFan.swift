import AppCore
import AppDesignTokens
import SwiftUI

struct ArcMenuFan<Item: Identifiable, Row: View>: View {
    let items: [Item]
    let layout: ArcMenuFanLayout
    let onSelect: (Item) -> Void
    let dismiss: () -> Void
    let row: (Item) -> Row

    @Environment(\.appTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @AccessibilityFocusState private var focusedIndex: Int?
    @GestureState private var highlighted: Int?

    var body: some View {
        ZStack {
            // A second touch can start on the trigger and slide onto an action.
            Color.clear
                .frame(width: layout.source.width, height: layout.source.height)
                .contentShape(Rectangle())
                .onTapGesture(perform: dismiss)
                .accessibilityHidden(true)
                .position(x: layout.source.midX, y: layout.source.midY)

            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                option(item, index: index)
                    .position(layout.centers[index])
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.layoutDirection, .leftToRight)
        .highPriorityGesture(slide)
        .onChange(of: highlighted) { _, index in
            if index != nil { HapticFeedback.selection() }
        }
        .accessibilityElement(children: .contain)
        .onAppear { focusedIndex = 0 }
    }

    private func option(_ item: Item, index: Int) -> some View {
        let active = highlighted == index
        return Button {
            HapticFeedback.selection()
            onSelect(item)
        } label: {
            surface(
                row(item)
                    .labelStyle(ArcMenuFanLabelStyle())
                    .frame(width: layout.diameter, height: layout.diameter)
            )
            .overlay {
                Circle().strokeBorder(active ? theme.primary : theme.border, lineWidth: active ? 2 : 0.5)
            }
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .scaleEffect(active && !reduceMotion ? 1.09 : 1)
        .animation(reduceMotion ? nil : AppMotion.quick, value: active)
        .accessibilityFocused($focusedIndex, equals: index)
    }

    private var slide: some Gesture {
        DragGesture(minimumDistance: 6)
            .updating($highlighted) { value, selection, _ in
                selection = layout.index(at: value.location)
            }
            .onEnded { value in
                guard let index = layout.index(at: value.location) else {
                    dismiss()
                    return
                }
                onSelect(items[index])
            }
    }

    @ViewBuilder
    private func surface<Content: View>(_ content: Content) -> some View {
        if reduceTransparency {
            content.background(theme.surface, in: Circle())
        } else {
            #if compiler(>=6.2) && (os(iOS) || os(macOS))
            if #available(iOS 26.0, macOS 26.0, *) {
                content.glassEffect(.regular, in: Circle())
            } else {
                content.background(.regularMaterial, in: Circle())
            }
            #else
            content.background(.regularMaterial, in: Circle())
            #endif
        }
    }
}

private struct ArcMenuFanLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: AppSpacing.extraSmall) {
            configuration.icon
                .font(.title2.weight(.semibold))
            configuration.title
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, AppSpacing.small)
    }
}

import AppDesignTokens
import SwiftUI

struct ArcMenuRows<Item: Identifiable, Row: View>: View {
    let items: [Item]
    let onSelect: (Item) -> Void
    let row: (Item) -> Row

    @Environment(\.appTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.dynamicTypeSize) private var typeSize
    @AccessibilityFocusState private var focusedIndex: Int?
    @State private var unfolded = false

    var body: some View {
        ViewThatFits(in: .vertical) {
            options.fixedSize(horizontal: false, vertical: true)
            ScrollView {
                options
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .padding(AppSpacing.small)
        .background {
            if reduceTransparency {
                theme.surface
            } else {
                Rectangle().fill(.regularMaterial)
            }
        }
        .clipShape(.rect(cornerRadius: AppRadius.large))
        .overlay {
            RoundedRectangle(cornerRadius: AppRadius.large)
                .strokeBorder(theme.border, lineWidth: 0.5)
                .allowsHitTesting(false)
        }
        .shadow(color: .black.opacity(0.14), radius: 16, y: 6)
        .accessibilityElement(children: .contain)
        .onAppear {
            focusedIndex = 0
            withAnimation(reduceMotion ? nil : AppMotion.spring) { unfolded = true }
        }
    }

    private var options: some View {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                Button {
                    onSelect(item)
                } label: {
                    row(item)
                        .appTextStyle(.body)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .offset(x: inset(for: index))
                        .padding(.trailing, items.count > 2 && !typeSize.isAccessibilitySize ? 12 : 0)
                        .padding(.horizontal, AppSpacing.small)
                        .padding(.vertical, AppSpacing.small)
                        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(ArcMenuPressStyle())
                .accessibilityFocused($focusedIndex, equals: index)
            }
        }
    }

    private func inset(for index: Int) -> CGFloat {
        guard items.count > 1, !typeSize.isAccessibilitySize else { return 0 }
        let progress = CGFloat(index) / CGFloat(items.count - 1)
        // A pair lines up after the reveal. Longer menus keep a symmetric arc.
        let distance = items.count == 2 ? 0 : 2 * progress - 1
        let resting = ArcWheelLayout.inset(distance, stride: 72)
        return unfolded || reduceMotion ? resting : ArcWheelLayout.inset(1 + progress, stride: 52)
    }
}

private struct ArcMenuPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(.primary.opacity(configuration.isPressed ? 0.09 : 0),
                        in: RoundedRectangle(cornerRadius: AppRadius.medium))
    }
}

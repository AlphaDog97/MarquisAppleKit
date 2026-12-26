import AppDesignTokens
import SwiftUI

struct ArcMenuRows<Item: Identifiable, Row: View>: View {
    let items: [Item]
    let onSelect: (Item) -> Void
    let row: (Item) -> Row

    @Environment(\.appTheme) private var theme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @ScaledMetric(relativeTo: .body) private var iconWidth: CGFloat = 24
    @AccessibilityFocusState private var focusedIndex: Int?

    var body: some View {
        ViewThatFits(in: .vertical) {
            options.fixedSize(horizontal: false, vertical: true)
            ScrollView {
                options
            }
            .scrollIndicators(.hidden)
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
        .onAppear { focusedIndex = 0 }
    }

    private var options: some View {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                Button {
                    onSelect(item)
                } label: {
                    row(item)
                        .labelStyle(ArcMenuRowLabelStyle(iconWidth: iconWidth))
                        .appTextStyle(.body)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(AppSpacing.small)
                        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(ArcMenuPressStyle())
                .accessibilityFocused($focusedIndex, equals: index)
            }
        }
    }
}

private struct ArcMenuRowLabelStyle: LabelStyle {
    let iconWidth: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: AppSpacing.small) {
            configuration.icon.frame(width: iconWidth)
            configuration.title
        }
    }
}

private struct ArcMenuPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(.primary.opacity(configuration.isPressed ? 0.09 : 0),
                        in: RoundedRectangle(cornerRadius: AppRadius.medium))
    }
}

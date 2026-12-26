import AppDesignTokens
import SwiftUI

/// Size of the largest uncompressed option, using the same styles as the popup.
struct ArcMenuLabelMeasure<Item: Identifiable, Row: View>: View {
    let items: [Item]
    let style: ArcMenuStyle
    let row: (Item) -> Row

    var body: some View {
        ZStack {
            ForEach(items) { item in
                if style == .inline {
                    row(item).labelStyle(ArcMenuInlineLabelStyle())
                } else {
                    row(item).labelStyle(ArcMenuFanLabelStyle())
                }
            }
        }
        .fixedSize()
        .hidden()
        .background {
            GeometryReader { proxy in
                Color.clear.preference(key: ArcMenuLabelSizeKey.self, value: proxy.size)
            }
        }
        .accessibilityHidden(true)
    }
}

enum ArcMenuLabelSizeKey: PreferenceKey {
    static var defaultValue: CGSize { .zero }

    static func reduce(value: inout CGSize, nextValue: () -> CGSize) {
        let next = nextValue()
        value = CGSize(width: max(value.width, next.width), height: max(value.height, next.height))
    }
}

struct ArcMenuInlineLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: AppSpacing.extraSmall) {
            configuration.icon
                .font(.title3.weight(.semibold))
            configuration.title
                .font(.caption.weight(.semibold))
                .lineLimit(1)
        }
    }
}

import AppDesignTokens
import SwiftUI

/// Candidate order is inline, fan, then rows. An explicit fan keeps its own label scaling.
struct ArcMenuLayouts {
    let style: ArcMenuStyle
    let count: Int

    var inline: Bool {
        (style == .inline || style == .adaptive) && (2...3).contains(count)
    }

    var fan: Bool {
        switch style {
        case .list: false
        case .fan: true
        case .inline: count == 3
        case .adaptive: count >= 3
        }
    }

    var needsMeasurement: Bool {
        inline || (style == .adaptive && fan)
    }

    func hasMeasurements(_ sizes: [ArcMenuStyle: CGSize]) -> Bool {
        (!inline || sizes[.inline] != nil) && (!fan || sizes[.fan] != nil)
    }
}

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
                Color.clear.preference(key: ArcMenuLabelSizeKey.self, value: [style: proxy.size])
            }
        }
        .accessibilityHidden(true)
    }
}

enum ArcMenuLabelSizeKey: PreferenceKey {
    static var defaultValue: [ArcMenuStyle: CGSize] { [:] }

    static func reduce(value: inout [ArcMenuStyle: CGSize], nextValue: () -> [ArcMenuStyle: CGSize]) {
        value.merge(nextValue()) { _, next in next }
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

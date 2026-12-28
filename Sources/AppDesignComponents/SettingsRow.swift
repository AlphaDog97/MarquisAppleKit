import AppDesignTokens
import SwiftUI

public struct SettingsRow<Trailing: View>: View {
    @Environment(\.appTheme) private var theme
    @ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 22
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let tint: Color?
    private let axis: Axis?
    private let minimumHeight: CGFloat
    private let systemImage: String?
    private let title: String
    private let subtitle: String?
    private let trailing: Trailing

    public init(
        systemImage: String? = nil,
        title: String,
        subtitle: String? = nil,
        tint: Color? = nil,
        axis: Axis? = nil,
        minimumHeight: CGFloat = 44,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.systemImage = systemImage
        self.title = title
        self.subtitle = subtitle
        self.tint = tint
        self.axis = axis
        self.minimumHeight = minimumHeight
        self.trailing = trailing()
    }

    public var body: some View {
        let stacked = axis.map { $0 == .vertical } ?? dynamicTypeSize.isAccessibilitySize
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppSpacing.small))
            : AnyLayout(HStackLayout(spacing: AppSpacing.medium))

        return layout {
            heading
                .frame(maxWidth: .infinity, alignment: .leading)
            trailing
        }
        .padding(.vertical, AppSpacing.small)
        .frame(minHeight: minimumHeight)
        .contentShape(Rectangle())
    }

    private var heading: some View {
        HStack(alignment: .firstTextBaseline, spacing: AppSpacing.medium) {
            if let systemImage {
                AppIcon(systemName: systemImage, size: iconSize)
                    .foregroundStyle(tint ?? theme.primary)
                    .frame(minWidth: 24)
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: AppSpacing.extraSmall) {
                Text(title)
                    .appTextStyle(.body)
                    .foregroundStyle(theme.textPrimary)

                if let subtitle {
                    Text(subtitle)
                        .appTextStyle(.metadata)
                        .foregroundStyle(theme.textSecondary)
                }
            }
        }
    }
}

public extension SettingsRow where Trailing == EmptyView {
    init(
        systemImage: String? = nil,
        title: String,
        subtitle: String? = nil,
        tint: Color? = nil,
        axis: Axis? = nil,
        minimumHeight: CGFloat = 44
    ) {
        self.init(
            systemImage: systemImage,
            title: title,
            subtitle: subtitle,
            tint: tint,
            axis: axis,
            minimumHeight: minimumHeight
        ) {
            EmptyView()
        }
    }
}

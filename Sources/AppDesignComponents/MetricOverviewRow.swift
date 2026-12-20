import AppDesignTokens
import SwiftUI

public struct MetricOverviewRow: View {
    @Environment(\.appTheme) private var theme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let valueColor: Color?
    private let title: String
    private let value: String
    private let subtitle: String?

    public init(
        title: String,
        value: String,
        subtitle: String? = nil,
        valueColor: Color? = nil
    ) {
        self.title = title
        self.value = value
        self.subtitle = subtitle
        self.valueColor = valueColor
    }

    public var body: some View {
        ViewThatFits(in: .horizontal) {
            if !dynamicTypeSize.isAccessibilitySize {
                HStack(alignment: .firstTextBaseline, spacing: AppSpacing.medium) {
                    heading.fixedSize(horizontal: true, vertical: false)
                    Spacer(minLength: 0)
                    metric.fixedSize(horizontal: true, vertical: false)
                }
            }

            VStack(alignment: .leading, spacing: AppSpacing.small) {
                heading
                metric
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: AppSpacing.extraSmall) {
            Text(title)
                .appTextStyle(.cardTitle)
                .foregroundStyle(theme.textPrimary)

            if let subtitle {
                Text(subtitle)
                    .appTextStyle(.metadata)
                    .foregroundStyle(theme.textSecondary)
            }
        }
    }

    private var metric: some View {
        Text(value)
            .appTextStyle(.metric)
            .monospacedDigit()
            .foregroundStyle(valueColor ?? theme.primary)
    }
}

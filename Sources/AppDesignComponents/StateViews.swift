import AppDesignTokens
import SwiftUI

public struct LoadingStateView: View {
    @Environment(\.appTheme) private var theme

    private let message: String
    private let progress: Double?
    private let fillsAvailableSpace: Bool
    private let padding: CGFloat

    /// Supply progress from zero to one for determinate loading.
    public init(
        _ message: String = "Loading…",
        progress: Double? = nil,
        fillsAvailableSpace: Bool = true,
        padding: CGFloat = AppSpacing.large
    ) {
        self.message = message
        self.progress = progress
        self.fillsAvailableSpace = fillsAvailableSpace
        self.padding = padding
    }

    public var body: some View {
        VStack(spacing: AppSpacing.medium) {
            if let progress {
                ProgressView(value: progress) {
                    messageLabel
                }
                .tint(theme.primary)
                .frame(maxWidth: 320)
            } else {
                ProgressView {
                    messageLabel
                }
                .tint(theme.primary)
            }
        }
        .padding(padding)
        .frame(
            maxWidth: fillsAvailableSpace ? .infinity : nil,
            maxHeight: fillsAvailableSpace ? .infinity : nil
        )
    }

    private var messageLabel: some View {
        Text(message)
            .appTextStyle(.supporting)
            .foregroundStyle(theme.textSecondary)
            .multilineTextAlignment(.center)
    }
}

public struct EmptyStateView: View {
    @Environment(\.appTheme) private var theme

    @ScaledMetric(relativeTo: .title) private var iconSize = 32.0

    private let systemImage: String?
    private let tint: Color?
    private let fillsAvailableSpace: Bool
    private let padding: CGFloat
    private let title: String
    private let message: String?
    private let actionTitle: String?
    private let action: (() -> Void)?

    public init(
        systemImage: String? = nil,
        title: String,
        message: String? = nil,
        actionTitle: String? = nil,
        tint: Color? = nil,
        fillsAvailableSpace: Bool = true,
        padding: CGFloat = AppSpacing.large,
        action: (() -> Void)? = nil
    ) {
        self.systemImage = systemImage
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.tint = tint
        self.fillsAvailableSpace = fillsAvailableSpace
        self.padding = padding
        self.action = action
    }

    public var body: some View {
        VStack(spacing: AppSpacing.medium) {
            if let systemImage {
                AppIcon(systemName: systemImage, size: iconSize)
                    .font(.system(size: iconSize, weight: .semibold))
                    .foregroundStyle(tint ?? theme.primary)
                    .accessibilityHidden(true)
            }

            VStack(spacing: AppSpacing.small) {
                Text(title)
                    .appTextStyle(.cardTitle)
                    .foregroundStyle(theme.textPrimary)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)

                if let message {
                    Text(message)
                        .appTextStyle(.body)
                        .foregroundStyle(theme.textSecondary)
                        .multilineTextAlignment(.center)
                }
            }

            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .appTextStyle(.control)
                        .multilineTextAlignment(.center)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .tint(tint ?? theme.primary)
            }
        }
        .padding(padding)
        .frame(
            maxWidth: fillsAvailableSpace ? .infinity : nil,
            maxHeight: fillsAvailableSpace ? .infinity : nil
        )
    }
}

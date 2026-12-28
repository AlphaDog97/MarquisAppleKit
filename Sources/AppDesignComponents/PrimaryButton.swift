import AppDesignTokens
import SwiftUI

public struct PrimaryButton: View {
    @Environment(\.appTheme) private var theme
    @ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 20
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let systemImage: String?
    private let loadingLabel: Text
    private let tint: Color?
    private let foreground: Color?
    private let expandsHorizontally: Bool
    private let title: String
    private let isLoading: Bool
    private let isDisabled: Bool
    private let action: () -> Void

    public init(
        _ title: String,
        isLoading: Bool = false,
        isDisabled: Bool = false,
        systemImage: String? = nil,
        loadingLabel: Text = Text("Loading"),
        tint: Color? = nil,
        foreground: Color? = nil,
        expandsHorizontally: Bool = true,
        action: @escaping () -> Void
    ) {
        self.systemImage = systemImage
        self.loadingLabel = loadingLabel
        self.tint = tint
        self.foreground = foreground
        self.expandsHorizontally = expandsHorizontally
        self.title = title
        self.isLoading = isLoading
        self.isDisabled = isDisabled
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: AppSpacing.small) {
                if systemImage != nil || isLoading {
                    ZStack {
                        if let systemImage {
                            AppIcon(systemName: systemImage, size: iconSize)
                                .opacity(isLoading ? 0 : 1)
                        }
                        ProgressView()
                            .controlSize(.small)
                            .tint(foreground ?? theme.onPrimary)
                            .opacity(isLoading ? 1 : 0)
                    }
                    .accessibilityHidden(true)
                }

                Text(title)
            }
        }
        .buttonStyle(AppPrimaryButtonStyle(
            isLoading: isLoading,
            tint: tint,
            foreground: foreground,
            minimumHeight: 44,
            cornerRadius: AppRadius.medium,
            verticalPadding: AppSpacing.medium,
            expandsHorizontally: expandsHorizontally
        ))
        .disabled(isDisabled || isLoading)
        .animation(reduceMotion ? nil : AppMotion.quick, value: isLoading)
        .accessibilityLabel(Text(title))
        .accessibilityValue(isLoading ? loadingLabel : Text(""))
    }
}

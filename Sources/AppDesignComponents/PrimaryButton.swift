import AppDesignTokens
import SwiftUI

public struct PrimaryButton: View {
    @Environment(\.appTheme) private var theme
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
                            Image(systemName: systemImage)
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
                    .appTextStyle(.control)
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(foreground ?? theme.onPrimary)
            .padding(.horizontal, AppSpacing.medium)
            .padding(.vertical, AppSpacing.medium)
            .frame(minWidth: 44, maxWidth: expandsHorizontally ? .infinity : nil, minHeight: 44)
            .background(tint ?? theme.primary)
            .clipShape(
                RoundedRectangle(
                    cornerRadius: AppRadius.medium,
                    style: .continuous
                )
            )
        }
        .buttonStyle(PrimaryButtonStyle(isLoading: isLoading))
        .disabled(isDisabled || isLoading)
        .animation(reduceMotion ? nil : AppMotion.quick, value: isLoading)
        .accessibilityLabel(Text(title))
        .accessibilityValue(isLoading ? loadingLabel : Text(""))
    }
}

private struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    let isLoading: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.78 : 1)
            .opacity(isEnabled || isLoading ? 1 : 0.55)
    }
}

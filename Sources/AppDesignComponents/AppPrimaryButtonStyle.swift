import AppDesignTokens
import SwiftUI

/// The primary button surface for native buttons with custom labels.
public struct AppPrimaryButtonStyle: ButtonStyle {
    @Environment(\.appTheme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    private let isLoading: Bool
    private let tint: Color?
    private let foreground: Color?
    private let minimumHeight: CGFloat
    private let cornerRadius: CGFloat
    private let verticalPadding: CGFloat
    private let expandsHorizontally: Bool

    public init(
        isLoading: Bool = false,
        tint: Color? = nil,
        foreground: Color? = nil,
        minimumHeight: CGFloat = 48,
        cornerRadius: CGFloat = 12,
        verticalPadding: CGFloat = 12,
        expandsHorizontally: Bool = false
    ) {
        self.isLoading = isLoading
        self.tint = tint
        self.foreground = foreground
        self.minimumHeight = minimumHeight
        self.cornerRadius = cornerRadius
        self.verticalPadding = verticalPadding
        self.expandsHorizontally = expandsHorizontally
    }

    public func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        configuration.label
            .appTextStyle(.control)
            .foregroundStyle(foreground ?? theme.onPrimary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, AppSpacing.medium)
            .padding(.vertical, verticalPadding)
            .frame(minWidth: 44, maxWidth: expandsHorizontally ? .infinity : nil, minHeight: minimumHeight)
            .background(tint ?? theme.primary)
            .clipShape(shape)
            .contentShape(shape)
            .opacity(configuration.isPressed ? 0.78 : 1)
            .opacity(isEnabled || isLoading ? 1 : 0.55)
    }
}

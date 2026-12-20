import AppDesignTokens
import SwiftUI

public struct CardContainer<Content: View>: View {
    @Environment(\.appTheme) private var theme

    private let padding: CGFloat
    private let alignment: Alignment
    private let expandsHorizontally: Bool
    private let cornerRadius: CGFloat
    private let background: Color?
    private let border: Color?
    private let borderWidth: CGFloat
    private let content: Content

    public init(
        padding: CGFloat = AppSpacing.medium,
        alignment: Alignment = .leading,
        expandsHorizontally: Bool = true,
        cornerRadius: CGFloat = AppRadius.medium,
        background: Color? = nil,
        border: Color? = nil,
        borderWidth: CGFloat = 1,
        @ViewBuilder content: () -> Content
    ) {
        self.padding = padding
        self.alignment = alignment
        self.expandsHorizontally = expandsHorizontally
        self.cornerRadius = cornerRadius
        self.background = background
        self.border = border
        self.borderWidth = borderWidth
        self.content = content()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        content
            .frame(maxWidth: expandsHorizontally ? .infinity : nil, alignment: alignment)
            .padding(padding)
            .background(background ?? theme.surface, in: shape)
            .clipShape(shape)
            .overlay {
                shape
                    .strokeBorder(border ?? theme.border, lineWidth: borderWidth)
                    .allowsHitTesting(false)
            }
    }
}

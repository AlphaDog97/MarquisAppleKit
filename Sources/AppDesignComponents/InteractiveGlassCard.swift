import AppDesignTokens
import SwiftUI

/// A reusable Liquid Glass surface for card-sized interactive content.
///
/// Use this view as the visual label of a `Button`, `NavigationLink`, or another
/// semantic control. The component owns only the shared card presentation so
/// navigation and business behavior remain in the consuming app.
@available(iOS 26.0, macOS 26.0, *)
public struct InteractiveGlassCard<Content: View>: View {
    private let padding: CGFloat
    private let cornerRadius: CGFloat
    private let tint: Color?
    private let alignment: Alignment
    private let expandsHorizontally: Bool
    private let isInteractive: Bool
    private let content: Content

    public init(
        padding: CGFloat = AppSpacing.medium,
        cornerRadius: CGFloat = AppRadius.medium,
        tint: Color? = nil,
        alignment: Alignment = .leading,
        expandsHorizontally: Bool = true,
        isInteractive: Bool = true,
        @ViewBuilder content: () -> Content
    ) {
        self.padding = padding
        self.cornerRadius = cornerRadius
        self.tint = tint
        self.alignment = alignment
        self.expandsHorizontally = expandsHorizontally
        self.isInteractive = isInteractive
        self.content = content()
    }

    public var body: some View {
        let shape = RoundedRectangle(
            cornerRadius: cornerRadius,
            style: .continuous
        )

        let surface = content
            .frame(maxWidth: expandsHorizontally ? .infinity : nil, alignment: alignment)
            .padding(padding)
            .contentShape(shape)

#if compiler(>=6.2)
        surface.glassEffect(.regular.tint(tint).interactive(isInteractive), in: shape)
#else
        surface
#endif
    }
}

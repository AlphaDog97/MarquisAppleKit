import AppDesignTokens
import SwiftUI

/// An inline notification list that resizes to its content when items are added or cleared.
public struct NotificationPanel<Item: Identifiable, Row: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.appTheme) private var theme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var measurement: ContentMeasurement?

    private let items: [Item]
    private let title: Text
    private let clearTitle: Text
    private let emptyState: EmptyStateView
    private let maximumContentHeight: CGFloat?
    private let rowSpacing: CGFloat
    private let padding: CGFloat
    private let onClear: (() -> Void)?
    private let onDismiss: (() -> Void)?
    private let row: (Item) -> Row

    /// The caller owns the items. Update them from `onClear` to show the empty state.
    public init(
        items: [Item],
        title: Text = Text("Notifications"),
        clearTitle: Text = Text("Clear all"),
        emptyState: EmptyStateView,
        maximumContentHeight: CGFloat? = nil,
        rowSpacing: CGFloat = AppSpacing.small,
        padding: CGFloat = AppSpacing.medium,
        onClear: (() -> Void)? = nil,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder row: @escaping (Item) -> Row
    ) {
        self.items = items
        self.title = title
        self.clearTitle = clearTitle
        self.emptyState = emptyState
        self.maximumContentHeight = maximumContentHeight
        self.rowSpacing = rowSpacing
        self.padding = padding
        self.onClear = onClear
        self.onDismiss = onDismiss
        self.row = row
    }

    public var body: some View {
        CardContainer(padding: padding) {
            VStack(alignment: .leading, spacing: AppSpacing.small) {
                header
                content
            }
        }
        .animation(reduceMotion ? nil : AppMotion.standard, value: items.isEmpty)
    }

    private var header: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppSpacing.extraSmall))
            : AnyLayout(HStackLayout(spacing: AppSpacing.small))

        return HStack(alignment: .top, spacing: AppSpacing.small) {
            layout {
                heading
                if !items.isEmpty, let onClear {
                    Button(action: onClear) {
                        clearTitle
                            .appTextStyle(.control)
                            .multilineTextAlignment(.leading)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(theme.primary)
                    .transition(listTransition)
                }
            }
            .frame(minHeight: 44)

            if let onDismiss {
                Button(action: onDismiss) {
                    AppIcon(systemName: "xmark", size: 18)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.textPrimary)
                        .frame(width: 32, height: 32)
                        .background(theme.border, in: Circle())
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close notifications")
            }
        }
    }

    private var heading: some View {
        title
            .appTextStyle(.cardTitle)
            .foregroundStyle(theme.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }

    private var content: some View {
        Group {
            if let maximumContentHeight {
                ScrollView {
                    measuredContent
                }
                .frame(height: min(measurement?.height ?? maximumContentHeight, maximumContentHeight))
            } else {
                measuredContent
                    .frame(height: measurement?.height, alignment: .top)
                    .clipped()
            }
        }
    }

    private var measuredContent: some View {
        ZStack(alignment: .top) {
            if items.isEmpty {
                emptyState
                    .transition(emptyStateTransition)
            } else {
                VStack(spacing: rowSpacing) {
                    ForEach(items) { item in
                        row(item)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .transition(.opacity)
                    }
                }
                .transition(listTransition)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        // Measure the content before constraining the viewport so a shorter state can shrink it.
        .onGeometryChange(for: ContentMeasurement.self) { [isEmpty = items.isEmpty] geometry in
            ContentMeasurement(height: geometry.size.height, isEmpty: isEmpty)
        } action: { newMeasurement in
            let clearing = measurement?.isEmpty == false && newMeasurement.isEmpty
            let resize = clearing ? Animation.easeInOut(duration: 0.24).delay(0.08) : AppMotion.standard
            withAnimation(reduceMotion ? nil : resize) {
                measurement = newMeasurement
            }
        }
        .animation(reduceMotion ? nil : AppMotion.standard, value: items.map(\.id))
    }

    private var listTransition: AnyTransition {
        guard !reduceMotion else { return .identity }
        return .asymmetric(
            insertion: .opacity,
            removal: .opacity.animation(.easeOut(duration: 0.12))
        )
    }

    private var emptyStateTransition: AnyTransition {
        guard !reduceMotion else { return .identity }
        return .asymmetric(
            insertion: .scale(scale: 0.97)
                .combined(with: .opacity)
                .animation(.easeOut(duration: 0.18).delay(0.16)),
            removal: .opacity
        )
    }
}

private struct ContentMeasurement: Equatable, Sendable {
    let height: CGFloat
    let isEmpty: Bool
}

import AppDesignTokens
import SwiftUI

/// Presents a draft selection in a larger preview and applies it on explicit confirmation.
public struct PreviewPicker<Item: Identifiable, Preview: View, Thumbnail: View>: View {
    @Environment(\.appTheme) private var theme
    @ScaledMetric(relativeTo: .body) private var minimumOptionWidth: CGFloat = 60
    @Binding private var selection: Item.ID?

    private let items: [Item]
    private let confirmTitle: Text
    private let accessibilityLabel: (Item) -> Text
    private let preview: (Item) -> Preview
    private let thumbnail: (Item) -> Thumbnail
    private let onConfirm: (Item) -> Void

    public init(
        items: [Item],
        selection: Binding<Item.ID?>,
        confirmTitle: Text,
        accessibilityLabel: @escaping (Item) -> Text,
        minimumOptionWidth: CGFloat = 60,
        @ViewBuilder preview: @escaping (Item) -> Preview,
        @ViewBuilder thumbnail: @escaping (Item) -> Thumbnail,
        onConfirm: @escaping (Item) -> Void
    ) {
        self.items = items
        _selection = selection
        self.confirmTitle = confirmTitle
        self.accessibilityLabel = accessibilityLabel
        precondition(minimumOptionWidth.isFinite && minimumOptionWidth > 0)
        _minimumOptionWidth = ScaledMetric(wrappedValue: minimumOptionWidth, relativeTo: .body)
        self.preview = preview
        self.thumbnail = thumbnail
        self.onConfirm = onConfirm
    }

    public var body: some View {
        let selectedItem = items.first { $0.id == selection }

        VStack(spacing: AppSpacing.medium) {
            if let selectedItem {
                preview(selectedItem)
                    .frame(maxWidth: .infinity)
            }

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: minimumOptionWidth), spacing: AppSpacing.small)],
                spacing: AppSpacing.small
            ) {
                ForEach(items) { item in
                    option(item)
                }
            }

            Button {
                if let selectedItem {
                    onConfirm(selectedItem)
                }
            } label: {
                confirmTitle
                    .appTextStyle(.control)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .tint(theme.primary)
            .disabled(selectedItem == nil)
        }
    }

    private func option(_ item: Item) -> some View {
        let isSelected = selection == item.id
        let shape = RoundedRectangle(cornerRadius: AppRadius.medium)

        return Button {
            selection = item.id
        } label: {
            thumbnail(item)
                .padding(AppSpacing.extraSmall)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(theme.primary.opacity(isSelected ? 0.10 : 0), in: shape)
                .overlay {
                    shape.strokeBorder(isSelected ? theme.primary : theme.border, lineWidth: isSelected ? 2 : 1)
                }
                .overlay(alignment: .topTrailing) {
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(theme.onPrimary)
                            .padding(4)
                            .background(theme.primary, in: Circle())
                            .padding(3)
                            .accessibilityHidden(true)
                    }
                }
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel(item))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

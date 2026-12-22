import AppDesignTokens
import SwiftUI

/// Previews a selection with either an explicit confirmation or an immediate binding.
public struct PreviewPicker<Item: Identifiable, Preview: View, Thumbnail: View>: View {
    @Environment(\.appTheme) private var theme
    @ScaledMetric(relativeTo: .body) private var minimumOptionWidth: CGFloat = 60
    @Binding private var selection: Item.ID?

    private let items: [Item]
    private let confirmation: (title: Text, apply: (Item) -> Void)?
    private let accessibilityLabel: (Item) -> Text
    private let preview: (Item) -> Preview
    private let thumbnail: (Item) -> Thumbnail
    private let identifier: ((Item) -> String)?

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
        confirmation = (confirmTitle, onConfirm)
        self.accessibilityLabel = accessibilityLabel
        precondition(minimumOptionWidth.isFinite && minimumOptionWidth > 0)
        _minimumOptionWidth = ScaledMetric(wrappedValue: minimumOptionWidth, relativeTo: .body)
        self.preview = preview
        self.thumbnail = thumbnail
        identifier = nil
    }

    /// Each tap writes directly to the setting. No draft or confirm button is created.
    public init(
        items: [Item],
        immediateSelection: Binding<Item.ID>,
        accessibilityLabel: @escaping (Item) -> Text,
        accessibilityIdentifier: ((Item) -> String)? = nil,
        minimumOptionWidth: CGFloat = 60,
        @ViewBuilder preview: @escaping (Item) -> Preview,
        @ViewBuilder thumbnail: @escaping (Item) -> Thumbnail
    ) {
        self.items = items
        _selection = Binding<Item.ID?>(immediateSelection)
        confirmation = nil
        identifier = accessibilityIdentifier
        self.accessibilityLabel = accessibilityLabel
        precondition(minimumOptionWidth.isFinite && minimumOptionWidth > 0)
        _minimumOptionWidth = ScaledMetric(wrappedValue: minimumOptionWidth, relativeTo: .body)
        self.preview = preview
        self.thumbnail = thumbnail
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
                    if let identifier {
                        option(item).accessibilityIdentifier(identifier(item))
                    } else {
                        option(item)
                    }
                }
            }

            if let confirmation {
                Button {
                    if let selectedItem {
                        confirmation.apply(selectedItem)
                    }
                } label: {
                    confirmation.title
                        .appTextStyle(.control)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(theme.primary)
                .disabled(selectedItem == nil)
            }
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

import AppDesignTokens
import SwiftUI

/// Offers thumbnails as one-shot actions, immediate settings, or a draft with confirmation.
public struct PreviewPicker<Item: Identifiable, Preview: View, Thumbnail: View>: View {
    @Environment(\.appTheme) private var theme
    @ScaledMetric(relativeTo: .body) private var minimumOptionWidth: CGFloat = 60
    @Binding private var selection: Item.ID?

    private enum Behavior {
        case action((Item) -> Void)
        case immediate
        case confirm(Text, (Item) -> Void)
    }

    private let items: [Item]
    private let behavior: Behavior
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
        self.init(
            items: items, selection: selection, behavior: .confirm(confirmTitle, onConfirm),
            accessibilityLabel: accessibilityLabel, identifier: nil,
            minimumOptionWidth: minimumOptionWidth, preview: preview, thumbnail: thumbnail
        )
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
        self.init(
            items: items, selection: Binding<Item.ID?>(immediateSelection), behavior: .immediate,
            accessibilityLabel: accessibilityLabel, identifier: accessibilityIdentifier,
            minimumOptionWidth: minimumOptionWidth, preview: preview, thumbnail: thumbnail
        )
    }

    /// Presents equally weighted choices when there is no initial selection to preview.
    public init(
        items: [Item],
        accessibilityLabel: @escaping (Item) -> Text,
        accessibilityIdentifier: ((Item) -> String)? = nil,
        minimumOptionWidth: CGFloat = 60,
        @ViewBuilder thumbnail: @escaping (Item) -> Thumbnail,
        onSelect: @escaping (Item) -> Void
    ) where Preview == EmptyView {
        self.init(
            items: items, selection: .constant(nil), behavior: .action(onSelect),
            accessibilityLabel: accessibilityLabel, identifier: accessibilityIdentifier,
            minimumOptionWidth: minimumOptionWidth, preview: { _ in EmptyView() }, thumbnail: thumbnail
        )
    }

    private init(
        items: [Item],
        selection: Binding<Item.ID?>,
        behavior: Behavior,
        accessibilityLabel: @escaping (Item) -> Text,
        identifier: ((Item) -> String)?,
        minimumOptionWidth: CGFloat,
        preview: @escaping (Item) -> Preview,
        thumbnail: @escaping (Item) -> Thumbnail
    ) {
        precondition(minimumOptionWidth.isFinite && minimumOptionWidth > 0)
        self.items = items
        _selection = selection
        self.behavior = behavior
        self.accessibilityLabel = accessibilityLabel
        self.identifier = identifier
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

            if case let .confirm(title, apply) = behavior {
                Button {
                    if let selectedItem {
                        apply(selectedItem)
                    }
                } label: {
                    title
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

    func choose(_ item: Item) {
        switch behavior {
        case .action(let onSelect): onSelect(item)
        case .immediate, .confirm: selection = item.id
        }
    }

    private func option(_ item: Item) -> some View {
        let isSelected = selection == item.id
        let shape = RoundedRectangle(cornerRadius: AppRadius.medium)

        return Button {
            choose(item)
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
                        AppIcon(systemName: "checkmark", size: 14)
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

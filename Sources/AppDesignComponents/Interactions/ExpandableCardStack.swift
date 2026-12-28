import AppDesignTokens
import SwiftUI

/// Overlapping cards with one expanded detail. Set `expandedID` to nil to close all cards.
public struct ExpandableCardStack<Data: RandomAccessCollection, Header: View, Detail: View>: View
where Data.Element: Identifiable {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding private var expandedID: Data.Element.ID?

    private let items: Data
    private let overlap: CGFloat
    private let cornerRadius: CGFloat
    private let background: (Data.Element) -> Color
    private let border: Color?
    private let identifier: ((Data.Element) -> String)?
    private let header: (Data.Element) -> Header
    private let detail: (Data.Element) -> Detail

    public init(
        _ items: Data,
        expandedID: Binding<Data.Element.ID?>,
        background: @escaping (Data.Element) -> Color,
        overlap: CGFloat = AppRadius.large,
        cornerRadius: CGFloat = AppRadius.large,
        border: Color? = nil,
        accessibilityIdentifier: ((Data.Element) -> String)? = nil,
        @ViewBuilder header: @escaping (Data.Element) -> Header,
        @ViewBuilder detail: @escaping (Data.Element) -> Detail
    ) {
        self.items = items
        _expandedID = expandedID
        precondition(overlap.isFinite && overlap >= 0)
        precondition(cornerRadius.isFinite && cornerRadius >= 0)
        self.overlap = overlap
        self.cornerRadius = cornerRadius
        self.background = background
        self.border = border
        self.identifier = accessibilityIdentifier
        self.header = header
        self.detail = detail
    }

    public var body: some View {
        let lastID = items.last?.id

        VStack(spacing: -overlap) {
            ForEach(items) { item in
                let isExpanded = expandedID == item.id

                VStack(alignment: .leading, spacing: 0) {
                    headerButton(for: item, isExpanded: isExpanded)

                    if isExpanded {
                        detail(item)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, AppSpacing.medium)
                            .padding(.bottom, AppSpacing.medium)
                            .transition(.opacity)
                    }
                }
                // Only the background extends beneath the next card's rounded corners.
                .padding(.bottom, item.id == lastID ? 0 : overlap)
                .background(background(item))
                .clipShape(.rect(cornerRadius: cornerRadius))
                .overlay {
                    if let border {
                        RoundedRectangle(cornerRadius: cornerRadius)
                            .strokeBorder(border, lineWidth: 1)
                            .allowsHitTesting(false)
                    }
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .animation(reduceMotion ? nil : AppMotion.spring, value: expandedID)
    }

    @ViewBuilder
    private func headerButton(for item: Data.Element, isExpanded: Bool) -> some View {
        let button = Button {
            expandedID = expandedID == item.id ? nil : item.id
        } label: {
            HStack(spacing: AppSpacing.small) {
                header(item)
                    .frame(maxWidth: .infinity, alignment: .leading)
                AppIcon(systemName: "chevron.down", size: 18)
                    .font(.subheadline.bold())
                    .rotationEffect(.degrees(isExpanded ? 180 : 0))
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, AppSpacing.medium)
            .padding(.vertical, AppSpacing.small)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(isExpanded ? Text("Expanded") : Text("Collapsed"))

        if let identifier {
            button.accessibilityIdentifier(identifier(item))
        } else {
            button
        }
    }
}

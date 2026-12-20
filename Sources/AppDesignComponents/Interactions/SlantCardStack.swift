import AppDesignTokens
import SwiftUI

/// Contiguous diagonal bands with a single expanded detail. Set `expandedID` to nil to close all bands.
public struct SlantCardStack<Data: RandomAccessCollection, Header: View, Detail: View>: View
where Data.Element: Identifiable {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding private var expandedID: Data.Element.ID?

    private let items: Data
    private let background: (Data.Element) -> Color
    private let header: (Data.Element) -> Header
    private let detail: (Data.Element) -> Detail
    private let rise: CGFloat

    public init(
        _ items: Data,
        expandedID: Binding<Data.Element.ID?>,
        background: @escaping (Data.Element) -> Color,
        rise: CGFloat = AppSpacing.large,
        @ViewBuilder header: @escaping (Data.Element) -> Header,
        @ViewBuilder detail: @escaping (Data.Element) -> Detail
    ) {
        self.items = items
        _expandedID = expandedID
        precondition(rise.isFinite && rise >= 0)
        self.rise = rise
        self.background = background
        self.header = header
        self.detail = detail
    }

    public var body: some View {
        VStack(spacing: -rise) {
            ForEach(items) { item in
                let isExpanded = expandedID == item.id
                let headerShape = SlantBand(rise: rise, cutsBottom: !isExpanded)

                VStack(spacing: 0) {
                    Button {
                        expandedID = expandedID == item.id ? nil : item.id
                    } label: {
                        header(item)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, AppSpacing.medium)
                            .padding(.vertical, AppSpacing.small)
                            .frame(minHeight: 44)
                            .padding(.top, rise)
                            .padding(.bottom, isExpanded ? 0 : rise)
                            .contentShape(headerShape)
                    }
                    .buttonStyle(.plain)
                    .accessibilityValue(isExpanded ? Text("Expanded") : Text("Collapsed"))

                    if isExpanded {
                        detail(item)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, AppSpacing.medium)
                            .padding(.bottom, rise + AppSpacing.small)
                            .transition(.opacity)
                    }
                }
                // The next band covers this one's bottom edge to avoid antialiasing gaps.
                .background(background(item), in: SlantBand(rise: rise, cutsBottom: item.id == items.last?.id))
                .contentShape(SlantBand(rise: rise, cutsBottom: item.id == items.last?.id))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .animation(reduceMotion ? nil : AppMotion.spring, value: expandedID)
    }
}

private struct SlantBand: Shape {
    let rise: CGFloat
    let cutsBottom: Bool

    var layoutDirectionBehavior: LayoutDirectionBehavior { .mirrors }

    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.minY + rise))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - (cutsBottom ? rise : 0)))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

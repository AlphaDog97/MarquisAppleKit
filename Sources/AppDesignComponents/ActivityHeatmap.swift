import AppDesignTokens
import SwiftUI

/// Seven days per row, arranged chronologically. Today's cell has a bright center.
public struct ActivityHeatmap: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding private var selection: Date?

    /// Supply one sample per day, including zero levels for days without activity.
    public struct Day: Identifiable {
        public var id: Date { date }
        public let date: Date
        public let level: Double

        public init(date: Date, level: Double) {
            precondition((0...1).contains(level))
            self.date = date
            self.level = level
        }
    }

    public enum CellStyle: Sendable {
        case circle
        case roundedRectangle
    }

    private let days: [Day]
    private let tint: Color
    private let columns: Int
    private let referenceDate: Date?
    private let label: Text
    private let leadingEmptyCells: Int
    private let cellStyle: CellStyle
    private let dayLabel: ((Day) -> Text)?
    private let cellFill: ((Day) -> Color)?
    private let dayAccessibilityValue: ((Day) -> Text)?

    /// Pass nil as the reference date to hide the reference marker.
    /// Use leadingEmptyCells to align the first date under a weekday heading.
    public init(
        _ days: [Day],
        selection: Binding<Date?>,
        tint: Color = .accentColor,
        columns: Int = 7,
        referenceDate: Date? = .now,
        label: Text = Text("Activity"),
        leadingEmptyCells: Int = 0,
        cellStyle: CellStyle = .circle,
        dayLabel: ((Day) -> Text)? = nil,
        cellFill: ((Day) -> Color)? = nil,
        dayAccessibilityValue: ((Day) -> Text)? = nil
    ) {
        precondition(columns > 0)
        precondition((0..<columns).contains(leadingEmptyCells))
        self.columns = columns
        self.referenceDate = referenceDate
        self.label = label
        self.days = days
        _selection = selection
        self.tint = tint
        self.leadingEmptyCells = leadingEmptyCells
        self.cellStyle = cellStyle
        self.dayLabel = dayLabel
        self.cellFill = cellFill
        self.dayAccessibilityValue = dayAccessibilityValue
    }

    public var body: some View {
        let column = GridItem(.flexible(minimum: 0), spacing: AppSpacing.extraSmall)
        LazyVGrid(columns: Array(repeating: column, count: columns), spacing: AppSpacing.extraSmall) {
            ForEach(0..<leadingEmptyCells, id: \.self) { _ in
                Color.clear
                    .modifier(HeatmapCellSize(style: cellStyle))
                    .accessibilityHidden(true)
            }
            ForEach(days) { day in
                let selected = selection.map { calendar.isDate($0, inSameDayAs: day.date) } == true
                let isReference = referenceDate.map { calendar.isDate(day.date, inSameDayAs: $0) } == true
                Button {
                    selection = day.date
                } label: {
                    cell(day, selected: selected, isReference: isReference)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(day.date, format: .dateTime.month(.wide).day().year()))
                .accessibilityValue(dayAccessibilityValue?(day) ?? Text(day.level, format: .percent))
                .accessibilityAddTraits(selected ? .isSelected : [])
                .animation(reduceMotion ? nil : AppMotion.standard, value: day.level)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
        .animation(reduceMotion ? nil : AppMotion.quick, value: selection)
    }

    func fill(for day: Day) -> Color {
        cellFill?(day) ?? (day.level > 0
            ? tint.opacity(0.22 + 0.78 * day.level)
            : Color.primary.opacity(0.12))
    }

    @ViewBuilder
    private func cell(_ day: Day, selected: Bool, isReference: Bool) -> some View {
        switch cellStyle {
        case .circle:
            Circle()
                .fill(fill(for: day))
                .overlay {
                    if isReference {
                        Circle().fill(.primary).padding(4)
                    }
                }
                .padding(2)
                .overlay {
                    if selected {
                        Circle().strokeBorder(.primary, lineWidth: 1.5)
                    }
                }
                .overlay {
                    if let dayLabel { dayLabel(day) }
                }
                .modifier(HeatmapCellSize(style: cellStyle))
        case .roundedRectangle:
            let shape = RoundedRectangle(cornerRadius: AppRadius.small)
            (dayLabel?(day) ?? Text(day.date, format: .dateTime.day()))
                .appTextStyle(.caption)
                .monospacedDigit()
                .foregroundStyle(Color.primary)
                .modifier(HeatmapCellSize(style: cellStyle))
                .background(fill(for: day), in: shape)
                .overlay {
                    if selected || isReference {
                        shape.strokeBorder(.primary, lineWidth: selected ? 1.5 : 0.75)
                    }
                }
        }
    }
}

private struct HeatmapCellSize: ViewModifier {
    let style: ActivityHeatmap.CellStyle

    @ViewBuilder
    func body(content: Content) -> some View {
        switch style {
        case .circle:
            content.aspectRatio(1, contentMode: .fit)
        case .roundedRectangle:
            content.frame(maxWidth: .infinity, minHeight: 44)
        }
    }
}

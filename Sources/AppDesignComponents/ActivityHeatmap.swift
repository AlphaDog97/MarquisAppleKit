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

    private let days: [Day]
    private let tint: Color
    private let columns: Int
    private let referenceDate: Date?
    private let label: Text

    /// Pass nil as the reference date to hide the reference marker.
    public init(
        _ days: [Day],
        selection: Binding<Date?>,
        tint: Color = .accentColor,
        columns: Int = 7,
        referenceDate: Date? = .now,
        label: Text = Text("Activity")
    ) {
        precondition(columns > 0)
        self.columns = columns
        self.referenceDate = referenceDate
        self.label = label
        self.days = days
        _selection = selection
        self.tint = tint
    }

    public var body: some View {
        let column = GridItem(.flexible(minimum: 0), spacing: AppSpacing.extraSmall)
        LazyVGrid(columns: Array(repeating: column, count: columns), spacing: AppSpacing.extraSmall) {
            ForEach(days) { day in
                let selected = selection.map { calendar.isDate($0, inSameDayAs: day.date) } == true
                let isReference = referenceDate.map { calendar.isDate(day.date, inSameDayAs: $0) } == true
                Button {
                    selection = day.date
                } label: {
                    Circle()
                        .fill(day.level > 0 ? tint.opacity(0.22 + 0.78 * day.level) : Color.primary.opacity(0.12))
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
                        .aspectRatio(1, contentMode: .fit)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(day.date, format: .dateTime.month(.wide).day().year()))
                .accessibilityValue(Text(day.level, format: .percent))
                .accessibilityAddTraits(selected ? .isSelected : [])
                .animation(reduceMotion ? nil : AppMotion.standard, value: day.level)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
        .animation(reduceMotion ? nil : AppMotion.quick, value: selection)
    }
}

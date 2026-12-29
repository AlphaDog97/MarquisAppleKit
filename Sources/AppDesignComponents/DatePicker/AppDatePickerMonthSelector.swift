import AppDesignTokens
import SwiftUI

struct AppDatePickerMonthSelector: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Binding var year: Int
    @Binding var month: Int

    let yearRange: ClosedRange<Int>
    let calendar: Calendar
    let accent: Color
    let labels: AppDatePickerLabels
    let onConfirm: () -> Void

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppSpacing.medium))
            : AnyLayout(HStackLayout(spacing: AppSpacing.large))

        return NavigationStack {
            layout {
                Picker(labels.monthLabel, selection: $month) {
                    ForEach(1...12, id: \.self) { month in
                        if let date = calendar.date(
                            from: DateComponents(year: year, month: month, day: 1)
                        ) {
                            Text(date, format: .dateTime.month(.wide)).tag(month)
                        }
                    }
                }

                Picker(labels.yearLabel, selection: $year) {
                    ForEach(Array(yearRange), id: \.self) { year in
                        Text(String(year)).tag(year)
                    }
                }
            }
            .padding(AppSpacing.large)
            .navigationTitle(labels.monthPickerTitle)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        onConfirm()
                    } label: {
                        AppIcon(systemName: "checkmark", size: 24)
                    }
                    .foregroundStyle(accent)
                    .accessibilityLabel(labels.doneAccessibilityLabel)
                }
            }
        }
        .appDatePickerPresentation()
    }
}

private extension View {
    @ViewBuilder
    func appDatePickerPresentation() -> some View {
        #if os(iOS)
        presentationDetents([.fraction(0.32), .large])
            .presentationDragIndicator(.visible)
        #else
        self
        #endif
    }
}

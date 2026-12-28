import AppDesignTokens
import SwiftUI

public struct AppDatePicker: View {
    @Environment(\.appTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.calendar) private var calendar

    @Binding private var beginDate: Date?
    @Binding private var endDate: Date?
    @Binding private var isDateRange: Bool

    private let accentColor: Color?
    private let minimumDate: Date?
    private let maximumDate: Date?
    private let excludedDates: [Date]
    private let firstWeekday: Int?
    private let allowsMonthPaging: Bool
    private let showsDateRangeToggle: Bool
    private let labels: AppDatePickerLabels
    private let decorations: [Date: AppDatePickerDecoration]
    private let monthSummary: [AppDatePickerSummaryItem]
    private let yearRange: ClosedRange<Int>?
    private let onVisibleMonthChange: ((Date) -> Void)?

    @ScaledMetric(relativeTo: .body) private var dayHeight: CGFloat = 44
    @State private var referenceMonth: Date
    @State private var pageOffset = 0
    @State private var showsMonthPicker = false
    @State private var monthPickerYear: Int
    @State private var monthPickerMonth: Int

    public init(
        beginDate: Binding<Date?>,
        endDate: Binding<Date?>,
        isDateRange: Binding<Bool>,
        accentColor: Color? = nil,
        minimumDate: Date? = nil,
        maximumDate: Date? = nil,
        excludedDates: [Date] = [],
        firstWeekday: Int? = nil,
        showsDateRangeToggle: Bool = false,
        labels: AppDatePickerLabels = .init(),
        decorations: [Date: AppDatePickerDecoration] = [:],
        monthSummary: [AppDatePickerSummaryItem] = [],
        yearRange: ClosedRange<Int>? = nil,
        initialMonth: Date? = nil,
        allowsMonthPaging: Bool = true,
        onVisibleMonthChange: ((Date) -> Void)? = nil
    ) {
        self._beginDate = beginDate
        self._endDate = endDate
        self._isDateRange = isDateRange
        self.accentColor = accentColor
        self.minimumDate = minimumDate
        self.maximumDate = maximumDate
        self.excludedDates = excludedDates
        self.firstWeekday = firstWeekday
        self.allowsMonthPaging = allowsMonthPaging
        self.showsDateRangeToggle = showsDateRangeToggle
        self.labels = labels
        self.decorations = decorations
        self.monthSummary = monthSummary
        self.yearRange = yearRange
        self.onVisibleMonthChange = onVisibleMonthChange

        let initialDate = initialMonth ?? beginDate.wrappedValue ?? .now
        let initialCalendar = Calendar.autoupdatingCurrent
        let components = initialCalendar.dateComponents([.year, .month], from: initialDate)
        self._referenceMonth = State(initialValue: initialDate)
        self._monthPickerYear = State(
            initialValue: components.year ?? initialCalendar.component(.year, from: initialDate)
        )
        self._monthPickerMonth = State(
            initialValue: components.month ?? initialCalendar.component(.month, from: initialDate)
        )
    }

    public var body: some View {
        VStack(spacing: AppSpacing.small) {
            header

            if !monthSummary.isEmpty {
                summaryRow
            }

            weekdayHeader
            monthPager

            if showsDateRangeToggle {
                Toggle(labels.rangeToggleTitle, isOn: $isDateRange)
                    .appTextStyle(.supporting)
                    .tint(accent)
                    .onChange(of: isDateRange) { _, isRange in
                        if !isRange, let beginDate {
                            endDate = beginDate
                        }
                    }
                    .padding(.top, AppSpacing.extraSmall)
            }
        }
        .tint(accent)
        .sheet(isPresented: $showsMonthPicker) {
            monthPickerSheet
        }
        .onChange(of: visibleMonth, initial: true) { _, _ in
            syncMonthPickerState()
            onVisibleMonthChange?(visibleMonth)
        }
    }

    private var accent: Color {
        accentColor ?? theme.primary
    }

    private var header: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppSpacing.extraSmall))
            : AnyLayout(HStackLayout(spacing: AppSpacing.small))

        return layout {
            Button {
                syncMonthPickerState()
                showsMonthPicker = true
            } label: {
                HStack(spacing: AppSpacing.small) {
                    Text(visibleMonth, format: .dateTime.month(.wide).year())
                        .appTextStyle(.cardTitle)
                        .foregroundStyle(theme.textPrimary)

                    AppIcon(systemName: "chevron.down", size: 16)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.textSecondary)
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack(spacing: AppSpacing.extraSmall) {
                monthNavigationButton(systemImage: "chevron.backward", delta: -1, label: labels.previousMonth)
                monthNavigationButton(systemImage: "chevron.forward", delta: 1, label: labels.nextMonth)
            }
        }
    }

    private func monthNavigationButton(systemImage: String, delta: Int, label: String) -> some View {
        let targetOffset = pageOffset + delta

        return Button {
            guard (-120...120).contains(targetOffset) else { return }
            withAnimation(reduceMotion ? nil : AppMotion.standard) {
                pageOffset = targetOffset
            }
        } label: {
            AppIcon(systemName: systemImage, size: 22)
                .font(.body.weight(.semibold))
                .foregroundStyle(theme.textSecondary)
                .frame(width: 36, height: 36)
                .background(theme.surface, in: Circle())
                .overlay(Circle().strokeBorder(theme.border))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!(-120...120).contains(targetOffset))
        .accessibilityLabel(label)
    }

    private var summaryRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: AppSpacing.small) {
                ForEach(monthSummary) { item in
                    Text(item.title)
                        .appTextStyle(.caption)
                        .foregroundStyle(item.color)
                        .padding(.horizontal, AppSpacing.small)
                        .padding(.vertical, AppSpacing.extraSmall)
                        .background(item.color.opacity(0.12), in: Capsule())
                }
            }
        }
    }

    private var weekdayHeader: some View {
        LazyVGrid(columns: weekdayColumns, spacing: AppSpacing.extraSmall) {
            ForEach(Array(localizedWeekdays.enumerated()), id: \.offset) { _, weekday in
                Text(weekday)
                    .appTextStyle(.metadata)
                    .foregroundStyle(theme.textSecondary)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    @ViewBuilder
    private var monthPager: some View {
        #if os(iOS)
        if allowsMonthPaging {
            TabView(selection: $pageOffset) {
                ForEach(-120...120, id: \.self) { offset in
                    monthGrid(for: month(at: offset))
                        .frame(maxHeight: .infinity, alignment: .top)
                        .tag(offset)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: monthGridHeight, alignment: .top)
        } else {
            monthGrid(for: visibleMonth)
                .frame(minHeight: monthGridHeight, alignment: .top)
        }
        #else
        monthGrid(for: visibleMonth)
            .frame(minHeight: monthGridHeight, alignment: .top)
        #endif
    }

    private var monthGridHeight: CGFloat { 6 * dayHeight + 5 * AppSpacing.extraSmall }

    private func monthGrid(for month: Date) -> some View {
        AppDatePickerMonthGrid(
            month: month,
            dayHeight: dayHeight,
            calendar: calendar,
            firstWeekday: firstWeekday,
            beginDate: beginDate,
            endDate: endDate,
            isDateRange: isDateRange,
            minimumDate: minimumDate,
            maximumDate: maximumDate,
            excludedDates: excludedDates,
            decorations: decorations,
            accent: accent,
            theme: theme,
            onSelect: select
        )
    }

    private var monthPickerSheet: some View {
        AppDatePickerMonthSelector(
            year: $monthPickerYear,
            month: $monthPickerMonth,
            yearRange: resolvedYearRange,
            calendar: calendar,
            accent: accent,
            labels: labels
        ) {
            applyMonthPickerSelection()
            showsMonthPicker = false
        }
    }

    private var visibleMonth: Date {
        month(at: pageOffset)
    }

    private func month(at offset: Int) -> Date {
        calendar.date(
            byAdding: .month,
            value: offset,
            to: startOfMonth(referenceMonth)
        ) ?? referenceMonth
    }

    private func startOfMonth(_ date: Date) -> Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: date)) ?? date
    }

    private var resolvedYearRange: ClosedRange<Int> {
        if let yearRange {
            return yearRange
        }
        let currentYear = calendar.component(.year, from: Date())
        return (currentYear - 100)...(currentYear + 100)
    }

    private var weekdayColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: AppSpacing.extraSmall), count: 7)
    }

    private var localizedWeekdays: [String] {
        let symbols = calendar.shortStandaloneWeekdaySymbols
        guard !symbols.isEmpty else { return [] }
        let requestedFirst = min(max(firstWeekday ?? calendar.firstWeekday, 1), symbols.count)
        let startIndex = requestedFirst - 1
        return Array(symbols[startIndex...]) + Array(symbols[..<startIndex])
    }

    private func select(_ date: Date) {
        let day = calendar.startOfDay(for: date)
        let selection = AppDatePickerSelectionLogic.select(
            day,
            beginDate: beginDate.map(calendar.startOfDay(for:)),
            endDate: endDate.map(calendar.startOfDay(for:)),
            isDateRange: isDateRange
        )
        beginDate = selection.beginDate
        endDate = selection.endDate
    }

    private func syncMonthPickerState() {
        let visibleYear = calendar.component(.year, from: visibleMonth)
        monthPickerYear = min(max(visibleYear, resolvedYearRange.lowerBound), resolvedYearRange.upperBound)
        monthPickerMonth = calendar.component(.month, from: visibleMonth)
    }

    private func applyMonthPickerSelection() {
        guard let month = calendar.date(
            from: DateComponents(year: monthPickerYear, month: monthPickerMonth, day: 1)
        ) else { return }

        referenceMonth = month
        pageOffset = 0
    }
}

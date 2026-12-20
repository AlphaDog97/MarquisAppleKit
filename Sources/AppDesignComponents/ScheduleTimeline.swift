import AppDesignTokens
import SwiftUI

/// A horizontal time axis that stacks overlapping events and marks the supplied current time.
public struct ScheduleTimeline<ID: Hashable>: View {
    public struct Event: Identifiable {
        public let id: ID
        public let title: Text
        public let interval: DateInterval
        public let tint: Color

        public init(id: ID, title: Text, interval: DateInterval, tint: Color = .accentColor) {
            self.id = id
            self.title = title
            self.interval = interval
            self.tint = tint
        }
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .caption) private var hourWidth: CGFloat = 78
    @ScaledMetric(relativeTo: .caption) private var headerHeight: CGFloat = 28
    @ScaledMetric(relativeTo: .caption) private var laneHeight: CGFloat = 32
    @Binding private var selection: ID?

    private let interval: DateInterval
    private let events: [Event]
    private let currentTime: Date?
    private let tint: Color
    private let tickInterval: TimeInterval
    private let minimumLanes: Int
    private let initialAnchor: UnitPoint
    private let accessibilityLabel: Text
    private let timeLabel: (Date) -> Text
    private var tickStep: TimeInterval {
        let tickCount = interval.duration / tickInterval
        return tickInterval * max(1, (tickCount / 48).rounded(.up))
    }

    private var inset: CGFloat { min(55, max(22, width(for: tickStep) / 2)) }

    /// Tick marks start at the beginning of the interval. Selection is owned by the caller.
    public init(
        interval: DateInterval,
        events: [Event],
        currentTime: Date? = nil,
        selection: Binding<ID?>,
        tickInterval: TimeInterval = 3_600,
        tint: Color = .accentColor,
        hourWidth: CGFloat = 78,
        minimumLanes: Int = 2,
        initialAnchor: UnitPoint = .center,
        accessibilityLabel: Text = Text("Schedule"),
        timeLabel: @escaping (Date) -> Text = { Text($0, format: .dateTime.hour().minute()) }
    ) {
        precondition(hourWidth.isFinite && hourWidth > 0 && minimumLanes >= 0)
        _hourWidth = ScaledMetric(wrappedValue: hourWidth, relativeTo: .caption)
        self.minimumLanes = minimumLanes
        self.initialAnchor = initialAnchor
        self.accessibilityLabel = accessibilityLabel
        self.timeLabel = timeLabel
        precondition(interval.duration.isFinite && interval.duration > 0)
        precondition(tickInterval.isFinite && tickInterval > 0)
        self.interval = interval
        self.events = events
        self.currentTime = currentTime
        _selection = selection
        self.tickInterval = tickInterval
        self.tint = tint
    }

    public var body: some View {
        let placements = Self.placements(for: events, in: interval)
        let lanes = (placements.map(\.lane).max() ?? -1) + 1
        let height = headerHeight + laneHeight * CGFloat(max(minimumLanes, lanes)) + 10

        ScrollView(.horizontal) {
            ZStack(alignment: .topLeading) {
                tickMarks(height: height)
                    .accessibilityHidden(true)

                ForEach(placements) { placement in
                    eventButton(placement)
                }

                if let currentTime, interval.contains(currentTime) {
                    cursor(at: currentTime, height: height)
                }
            }
            .frame(width: width(for: interval.duration) + 2 * inset, height: height, alignment: .topLeading)
            // Dates always progress from left to right on the chart.
            .environment(\.layoutDirection, .leftToRight)
        }
        .scrollIndicators(.hidden)
        .defaultScrollAnchor(initialAnchor)
        .animation(reduceMotion ? nil : AppMotion.standard, value: selection)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityLabel)
    }

    private func tickMarks(height: CGFloat) -> some View {
        let count = min(48, (interval.duration / tickStep).rounded(.down))

        return ForEach(0...Int(count), id: \.self) { index in
            let offset: TimeInterval = index == 0 ? 0 : Double(index) * tickStep
            let time = interval.start.addingTimeInterval(offset)

            VStack(spacing: 3) {
                timeLabel(time)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(width: inset * 2)

                Rectangle()
                    .fill(.secondary.opacity(0.25))
                    .frame(width: 1)
            }
            .frame(height: height)
            .offset(x: width(for: offset))
        }
    }

    private func eventButton(_ placement: Placement) -> some View {
        let duration = placement.end.timeIntervalSince(placement.start)
        let length = max(1, width(for: duration) - 3)
        let isSelected = selection == placement.event.id

        return Button {
            selection = isSelected ? nil : placement.event.id
        } label: {
            placement.event.title
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .padding(.horizontal, min(8, length / 5))
                .frame(width: length, height: laneHeight - 5, alignment: .leading)
                .background(placement.event.tint.opacity(isSelected ? 0.36 : 0.18), in: .rect(cornerRadius: 7))
                .overlay {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 7)
                            .strokeBorder(placement.event.tint, lineWidth: 2)
                    }
                }
                .clipped()
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityValue(Text("\(timeLabel(placement.event.interval.start)) – \(timeLabel(placement.event.interval.end))"))
        .offset(x: x(for: placement.start), y: headerHeight + CGFloat(placement.lane) * laneHeight)
    }

    private func cursor(at time: Date, height: CGFloat) -> some View {
        VStack(spacing: 0) {
            Circle()
                .fill(tint)
                .frame(width: 6, height: 6)

            Rectangle()
                .fill(tint)
                .frame(width: 1.5)
        }
        .frame(height: height - headerHeight + 7)
        .offset(x: x(for: time) - 3, y: headerHeight - 7)
        .animation(reduceMotion ? nil : AppMotion.standard, value: time)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Current time")
        .accessibilityValue(timeLabel(time))
    }

    private func x(for date: Date) -> CGFloat {
        inset + width(for: date.timeIntervalSince(interval.start))
    }

    private func width(for duration: TimeInterval) -> CGFloat {
        hourWidth * (duration / 3_600)
    }

    struct Placement: Identifiable {
        let event: Event
        let start: Date
        let end: Date
        let lane: Int

        var id: ID { event.id }
    }

    static func placements(for events: [Event], in interval: DateInterval) -> [Placement] {
        var laneEnds: [Date] = []

        return events.sorted { $0.interval.start < $1.interval.start }.compactMap { event in
            let start = max(interval.start, event.interval.start)
            let end = min(interval.end, event.interval.end)
            guard start < end else { return nil }

            let lane = laneEnds.firstIndex { $0 <= start } ?? laneEnds.endIndex
            if lane == laneEnds.endIndex {
                laneEnds.append(end)
            } else {
                laneEnds[lane] = end
            }

            return Placement(event: event, start: start, end: end, lane: lane)
        }
    }
}

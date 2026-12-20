import AppDesignComponents
import SwiftUI

struct ScheduleEffectsDemo: View {
    enum Effect {
        case arcProgress
        case timeline
    }

    let effect: Effect
    let isThumbnail: Bool
    let isVisible: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var progress = 0.62
    @State private var selectedEvent: String? = "crit"

    private static let scheduleStart = Calendar.current.startOfDay(for: .now).addingTimeInterval(16 * 3_600)
    private static let scheduleDuration: TimeInterval = 4 * 3_600
    private let accent = Color(red: 1, green: 0.35, blue: 0.13)

    var body: some View {
        let playsPreview = isThumbnail && isVisible && !reduceMotion && scenePhase == .active

        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 16) {
                switch effect {
                case .arcProgress:
                    arcExample
                case .timeline:
                    timelineExample
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: isThumbnail ? 270 : 248, alignment: .leading)
            .foregroundStyle(.white)
            .background(Color(red: 0.08, green: 0.075, blue: 0.085), in: .rect(cornerRadius: 24))
            .environment(\.colorScheme, .dark)

            if !isThumbnail {
                Slider(value: $progress, in: 0...1) {
                    Text(effect == .arcProgress ? "Arc position" : "Time of day")
                }
                .tint(accent)
            }
        }
        .task(id: playsPreview) {
            guard playsPreview else { return }
            let frames = [0.62, 0.74, 0.83, 0.18, 0.32, 0.46]
            var index = 0

            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .milliseconds(640))
                    try Task.checkCancellation()
                } catch {
                    return
                }
                index = (index + 1) % frames.count
                progress = frames[index]
            }
        }
    }

    private var arcExample: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Sunset")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            Text("Golden hour")
                .font(.title2.weight(.semibold))
            Text("in \(Int(((1 - progress) * 100).rounded())) min")
                .font(.headline)
                .foregroundStyle(accent)
                .monospacedDigit()

            ArcTrackProgress(progress: progress, tint: accent, label: Text("Time until golden hour"))
                .frame(height: 104)

            Text("6:42 PM")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
    }

    private var timelineExample: some View {
        let start = Self.scheduleStart
        let range = DateInterval(start: start, duration: Self.scheduleDuration)
        let now = start.addingTimeInterval(progress * range.duration)
        let events = scheduleEvents

        return VStack(alignment: .leading, spacing: 10) {
            Text("Now · \(now, format: .dateTime.hour().minute())")
                .font(.caption.weight(.semibold))
                .foregroundStyle(accent)
                .monospacedDigit()

            let title = events.first(where: { $0.id == selectedEvent })?.title ?? Text("Afternoon schedule")
            title
                .font(.title2.weight(.semibold))
                .lineLimit(1)

            ScheduleTimeline(
                interval: range,
                events: events,
                currentTime: now,
                selection: $selectedEvent,
                tint: accent
            )
        }
    }

    private var scheduleEvents: [ScheduleTimeline<String>.Event] {
        [
            .init(id: "review", title: Text("Review"), interval: hours(0.15, 1.25), tint: .indigo),
            .init(id: "crit", title: Text("Design crit"), interval: hours(1.55, 2.58), tint: accent),
            .init(id: "notes", title: Text("Notes"), interval: hours(2.15, 3.25), tint: .mint),
            .init(id: "gym", title: Text("Gym"), interval: hours(2.9, 3.85), tint: .purple)
        ]
    }

    private func hours(_ start: Double, _ end: Double) -> DateInterval {
        DateInterval(
            start: Self.scheduleStart.addingTimeInterval(start * 3_600),
            end: Self.scheduleStart.addingTimeInterval(end * 3_600)
        )
    }
}

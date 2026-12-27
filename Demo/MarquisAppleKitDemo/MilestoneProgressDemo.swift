import AppDesignComponents
import SwiftUI

struct MilestoneProgressDemo: View {
    let isThumbnail: Bool
    let isVisible: Bool

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var minute: Double
    @State private var spacing: MilestoneProgress.Spacing = .equal

    // All times are in minutes relative to departure.
    private static let departure = Calendar.current.startOfDay(for: .now).addingTimeInterval(10 * 3_600)
    private static let flightDuration = 135.0
    private let bagDropDeadline = -60.0

    init(isThumbnail: Bool, isVisible: Bool) {
        self.isThumbnail = isThumbnail
        self.isVisible = isVisible
        _minute = State(initialValue: isThumbnail ? Self.flightDuration - 53 : 45)
    }

    private var card: some ShapeStyle {
        Color(uiColor: .secondarySystemGroupedBackground)
            .shadow(.drop(color: .black.opacity(0.1), radius: 9, y: 3))
    }

    var body: some View {
        let play = isThumbnail && isVisible && scenePhase == .active && !reduceMotion
        VStack(spacing: 24) {
            MilestoneProgress(
                progress: minute / Self.flightDuration,
                start: .init(Text("LHR"), subtitle: Text("London")),
                end: .init(Text("OPO"), subtitle: Text("Porto")),
                marker: Image(systemName: "airplane"),
                caption: minute < 0 ? Text("At LHR") : Text("Arrived"),
                tint: .blue
            )
            .countdown(minute < 0 ? .zero : remaining(until: Self.flightDuration)) { Text("\($0) left") }
            .padding(.horizontal, 22)
            .padding(.vertical, 18)
            .background(card, in: .rect(cornerRadius: 26))

            if !isThumbnail {
                VStack(spacing: 12) {
                    Picker("Milestone spacing", selection: $spacing) {
                        Text("Equal spacing").tag(MilestoneProgress.Spacing.equal)
                        Text("By duration").tag(MilestoneProgress.Spacing.proportional)
                    }
                    .pickerStyle(.segmented)
                    itinerary
                }
                timeControl
            }
        }
        .task(id: play) {
            guard play else { return }
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .seconds(1.5))
                    try Task.checkCancellation()
                } catch {
                    return
                }
                minute = (minute + 15).truncatingRemainder(dividingBy: Self.flightDuration)
            }
        }
    }

    private var itinerary: some View {
        typealias Stage = (title: Text, minute: Double, symbol: String)
        let deadlines: [Stage] = [
            (Text("Bag drop closes"), bagDropDeadline, "suitcase.fill"),
            (Text("Boarding"), -30, "figure.walk"),
            (Text("Departure"), 0, "airplane.departure")
        ]
        let arrival: Stage = (Text("Arrival"), Self.flightDuration, "airplane")
        let stage = deadlines.first { $0.minute > minute } ?? arrival
        return MilestoneProgress(
            milestones: (deadlines + [arrival]).map { .init($0.title, at: date($0.minute)) },
            currentTime: date(minute),
            spacing: spacing,
            marker: Image(systemName: stage.symbol),
            caption: Text("Arrived in Porto"),
            tint: .blue
        )
        .countdown(remaining(until: stage.minute), color: countdownColor(for: stage.minute)) {
            Text("\(stage.title) in \($0)")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 20)
        .background(card, in: .rect(cornerRadius: 24))
    }

    private func remaining(until target: Double) -> Duration {
        .seconds((target - minute) * 60)
    }

    private func countdownColor(for target: Double) -> Color {
        guard target != Self.flightDuration else { return .secondary }
        return switch target - minute {
        case ...5: .red
        case ...15: .orange
        default: .secondary
        }
    }

    private var timeControl: some View {
        let time = Text(date(minute), style: .time)
        let range = (bagDropDeadline - 30)...Self.flightDuration
        let scrubTime = Binding(
            get: { minute },
            set: { value in withTransaction(\.isContinuous, true) { minute = value } }
        )
        return VStack(spacing: 8) {
            Stepper(value: $minute, in: range, step: 1) {
                LabeledContent("Trip time") { time.monospacedDigit() }
            }
            .accessibilityValue(time)
            Slider(value: scrubTime, in: range, step: 1) {
                Text("Trip time")
            }
            .accessibilityValue(time)
        }
    }

    private func date(_ minute: Double) -> Date {
        Self.departure.addingTimeInterval(minute * 60)
    }
}

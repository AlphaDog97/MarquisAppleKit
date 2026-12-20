import AppDesignComponents
import SwiftUI

struct ActivityEffectsDemo: View {
    enum Effect { case inbox, timer, streak, checklist }

    let effect: Effect
    let isThumbnail: Bool
    let isVisible: Bool

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.calendar) private var calendar

    @State private var messages = Self.inbox
    @State private var lastAction: String?
    @State private var run = Run.ready
    @State private var selectedDate: Date?
    @State private var completed: Set<String> = ["Book dentist", "Reply to Sam"]
    @State private var previewSeconds = 5

    private let accent = Color(red: 1, green: 0.35, blue: 0.13)

    var body: some View {
        let play = isThumbnail && isVisible && scenePhase == .active && !reduceMotion
        VStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 12) {
                switch effect {
                case .inbox:
                    inbox
                case .timer:
                    timer
                case .streak:
                    streak
                case .checklist:
                    Text("Today").foregroundStyle(.secondary)
                    ProgressChecklist(Self.tasks, completed: $completed, tint: accent) { Text($0.id) }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 266, alignment: .topLeading)
            .padding(20)
            .background(Color(red: 0.082, green: 0.075, blue: 0.086))
            .clipShape(.rect(cornerRadius: 25))
            .environment(\.colorScheme, .dark)
            .tint(accent)

            if !isThumbnail {
                controls
            }
        }
        .frame(maxWidth: 340)
        .task(id: play) {
            guard play else { return }
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: effect == .timer ? .seconds(1) : .milliseconds(1_500))
                    try Task.checkCancellation()
                } catch {
                    return
                }
                advancePreview()
            }
        }
    }

    @ViewBuilder
    private var inbox: some View {
        Text("Inbox · \(messages.count)").foregroundStyle(.secondary)
        if messages.isEmpty {
            Label("Inbox clear", systemImage: "checkmark.circle")
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 180)
        } else {
            SwipeActionStack(messages, leadingAction: Text("Later"), trailingAction: Text("Reply")) { message, edge in
                lastAction = edge == .leading ? "Snoozed · \(message.subject)" : "Replied to \(message.sender)"
                messages.removeAll { $0.id == message.id }
            } card: { message in
                CardContainer {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(message.sender).font(.caption).foregroundStyle(.secondary)
                        Text(message.subject).font(.title3.bold())
                        Text(message.body).font(.subheadline)
                    }
                    .frame(minHeight: 100, alignment: .leading)
                }
                .environment(\.colorScheme, .light)
            }
        }
    }

    @ViewBuilder
    private var timer: some View {
        Text(isThumbnail ? "Running" : run.title)
            .font(.headline)
            .foregroundStyle(accent)
        TimelineView(.animation(minimumInterval: 0.2, paused: !run.isRunning || scenePhase != .active)) { _ in
            ElapsedTimeProgress(
                elapsed: isThumbnail ? .seconds(previewSeconds) : run.elapsed,
                goal: .seconds(30),
                label: Text("Warm-up · 30 sec goal")
            )
        }
        Spacer(minLength: 12)
        HStack(spacing: 20) {
            Button {
                run = run.isRunning ? .paused(run.elapsed) : .running(since: .now - run.resumeOffset)
            } label: {
                Image(systemName: isThumbnail || run.isRunning ? "pause.fill" : "play.fill")
                    .frame(width: 58, height: 58)
                    .background(accent, in: Circle())
                    .foregroundStyle(.black)
            }
            .accessibilityLabel(run.isRunning ? "Pause" : run.resumeOffset == .zero ? "Start" : "Resume")
            if isThumbnail || run.canStop {
                Button {
                    run = .finished(run.elapsed)
                } label: {
                    Image(systemName: "stop.fill")
                        .frame(width: 58, height: 58)
                        .background(.white.opacity(0.12), in: Circle())
                }
                .accessibilityLabel("Stop")
            }
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var streak: some View {
        let days = activityDays
        Text("Meditate").foregroundStyle(.secondary)
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text("\(days.reversed().prefix { $0.level > 0 }.count)").font(.largeTitle.bold())
            Text("days in a row").font(.subheadline.weight(.semibold))
        }
        ActivityHeatmap(days, selection: $selectedDate, tint: accent)
    }

    @ViewBuilder
    private var controls: some View {
        switch effect {
        case .inbox:
            Text(lastAction ?? "Swipe a card toward Later or Reply.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("Reset inbox", systemImage: "arrow.counterclockwise") {
                messages = Self.inbox
                lastAction = nil
            }
            .disabled(messages.count == Self.inbox.count)
        case .timer:
            Button("Reset timer", systemImage: "arrow.counterclockwise") { run = .ready }
                .disabled(run.isRunning || run.elapsed == .zero)
        case .streak:
            if let day = activityDays.first(where: { $0.date == selectedDate }) ?? activityDays.last {
                Text("\(day.date.formatted(date: .abbreviated, time: .omitted)) · \(Int((day.level * 20).rounded())) min")
                    .monospacedDigit()
            }
        case .checklist:
            Button("Clear completed", systemImage: "arrow.counterclockwise") { completed.removeAll() }
                .disabled(completed.isEmpty)
        }
    }

    private func advancePreview() {
        switch effect {
        case .inbox:
            withAnimation(.easeInOut(duration: 0.4)) {
                if messages.count > 1 {
                    messages.removeFirst()
                } else {
                    messages = Self.inbox
                }
            }
        case .timer:
            previewSeconds = (previewSeconds + 1) % 31
        case .streak:
            let dates = activityDays.map(\.date)
            let next = dates.firstIndex { $0 == selectedDate }.map { $0 + 1 } ?? 0
            selectedDate = next == dates.count ? dates.first : dates[next]
        case .checklist:
            if let task = Self.tasks.first(where: { !completed.contains($0.id) }) {
                completed.insert(task.id)
            } else {
                completed.removeAll()
            }
        }
    }

    private var activityDays: [ActivityHeatmap.Day] {
        let today = calendar.startOfDay(for: .now)
        let minutes = [
             0, 0,  0,  4,  0,  0,  0,
             0, 0,  7,  0,  0,  0,  5,
             5, 7,  8, 11,  8,  9, 13,
            10, 8, 13,  8, 15, 11, 16,
            18, 9, 16, 14, 11, 20, 10
        ]
        return minutes.enumerated().compactMap { index, value in
            let offset = index + 1 - minutes.count
            guard let date = calendar.date(byAdding: .day, value: offset, to: today) else { return nil }
            return ActivityHeatmap.Day(date: date, level: Double(value) / 20)
        }
    }

    private struct Message: Identifiable {
        let sender: String
        let subject: String
        let body: String
        var id: String { subject }
    }

    private static let inbox = [
        Message(sender: "Mia", subject: "Q4 roadmap draft", body: "Can you take a look before Monday?"),
        Message(sender: "Sam", subject: "Friday hike", body: "Meet at the north entrance at eight?"),
        Message(sender: "Ren", subject: "New sketches", body: "Which direction do you prefer?")
    ]

    private enum Run {
        case ready
        case running(since: ContinuousClock.Instant)
        case paused(Duration)
        case finished(Duration)

        var title: String {
            switch self {
            case .ready: "Ready"
            case .running: "Running"
            case .paused: "Paused"
            case .finished: "Finished"
            }
        }

        var isRunning: Bool {
            if case .running = self { return true }
            return false
        }

        var canStop: Bool {
            switch self {
            case .running, .paused: true
            case .ready, .finished: false
            }
        }

        var elapsed: Duration {
            switch self {
            case .ready: .zero
            case .running(let start): start.duration(to: .now)
            case .paused(let elapsed), .finished(let elapsed): elapsed
            }
        }

        var resumeOffset: Duration {
            if case .paused(let elapsed) = self { return elapsed }
            return .zero
        }
    }

    private struct TaskItem: Identifiable {
        let id: String
    }

    private static let tasks = ["Book dentist", "Reply to Sam", "Pick up keys"].map(TaskItem.init)
}

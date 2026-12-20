import Foundation
import SwiftUI
import Testing
@testable import AppDesignComponents

@MainActor
struct ScheduleTimelineTests {
    @Test func arcProgressClampsToTheTrack() {
        #expect(ArcTrackProgress(progress: -.infinity).progress == 0)
        #expect(ArcTrackProgress(progress: .nan).progress == 0)
        #expect(ArcTrackProgress(progress: 0.65).progress == 0.65)
        #expect(ArcTrackProgress(progress: 1.25).progress == 1)
    }

    @Test func clipsEventsToTheVisibleInterval() {
        let timeline = interval(10, 40)
        let events = [
            event("before", 0, 10),
            event("left", 5, 20),
            event("right", 25, 50),
            event("after", 40, 50)
        ]

        let placements = ScheduleTimeline<String>.placements(for: events, in: timeline)

        #expect(placements.map(\.id) == ["left", "right"])
        #expect(placements.first?.start == timeline.start)
        #expect(placements.last?.end == timeline.end)
    }

    @Test func overlappingEventsUseSeparateLanesAndReuseFreedLanes() {
        let events = [
            event("adjacent", 20, 30),
            event("overlap", 10, 25),
            event("first", 5, 20)
        ]

        let placements = ScheduleTimeline<String>.placements(for: events, in: interval(0, 40))

        #expect(placements.map(\.id) == ["first", "overlap", "adjacent"])
        #expect(placements.map(\.lane) == [0, 1, 0])
    }

    private func event(_ id: String, _ start: TimeInterval, _ end: TimeInterval) -> ScheduleTimeline<String>.Event {
        .init(id: id, title: Text(id), interval: interval(start, end))
    }

    private func interval(_ start: TimeInterval, _ end: TimeInterval) -> DateInterval {
        DateInterval(
            start: Date(timeIntervalSinceReferenceDate: start),
            end: Date(timeIntervalSinceReferenceDate: end)
        )
    }
}

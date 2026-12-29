import Foundation
import SwiftUI
import Testing
@testable import AppDesignComponents

@MainActor
struct MilestoneProgressTests {
    @Test func manualProgressStaysOnTheTrack() {
        func track(_ progress: Double) -> MilestoneProgress {
            MilestoneProgress(
                progress: progress,
                start: .init(Text("Start")),
                intermediate: [.init(Text("Checkpoint"))],
                end: .init(Text("Finish")),
                marker: Image(systemName: "bicycle")
            )
        }

        #expect(track(0.5).liveInterval == nil)
        #expect(track(.nan).position == 0)
        #expect(track(-0.5).position == 0)
        #expect(track(0.5).position == 0.5)
        #expect(track(1.5).position == 1)

        #expect(track(0).nextIndex == 1)
        #expect(track(0.5).nextIndex == 2)
        #expect(track(1.0.nextDown).nextIndex == 2)
        #expect(track(1).nextIndex == nil)
        #expect(track(0.5.nextDown).nextIndex == 1)
    }

    @Test func timedProgressUsesEachSegmentsDuration() {
        // The first 20 minutes and the next 80 minutes each occupy half the track.
        #expect(itinerary(at: 10).position == 0.25)
        #expect(itinerary(at: 20).position == 0.5)
        #expect(itinerary(at: 60).position == 0.75)
        #expect(itinerary(at: 60).progress == 0.6)
    }

    @Test func proportionalSpacingPreservesElapsedTimeAndChangesOnlyTheLayout() {
        let equal = itinerary(at: 60)
        let proportional = itinerary(at: 60, spacing: .proportional)
        #expect(equal.nodePositions == [0, 0.5, 1])
        #expect(proportional.nodePositions == [0, 0.2, 1])
        #expect(proportional.position == 0.6)
        #expect(proportional.progress == equal.progress)
        #expect(proportional.nextIndex == equal.nextIndex)
        #expect(itinerary(at: 20, spacing: .proportional).position == 0.2)
        #expect(itinerary(at: -5, spacing: .proportional).position == 0)
        #expect(itinerary(at: 110, spacing: .proportional).position == 1)
    }

    @Test func liveTrackKeepsTheFullIntervalAcrossSnapshots() {
        let start = Date(timeIntervalSinceReferenceDate: 42_000)
        let end = start.addingTimeInterval(6_000)
        let milestones: [MilestoneProgress.Milestone] = [
            .init(Text("Start"), at: start),
            .init(Text("Stop"), at: start.addingTimeInterval(1_200)),
            .init(Text("End"), at: end)
        ]
        let cases: [(Double, Double, Int?)] = [
            (-1, 0, 0), (0, 0, 1), (1_200, 0.2, 2), (3_600, 0.6, 2), (6_000, 1, nil), (6_001, 1, nil)
        ]
        for (offset, fraction, next) in cases {
            let track = MilestoneProgress(
                liveActivityMilestones: milestones,
                snapshotTime: start.addingTimeInterval(offset),
                marker: Image(systemName: "train.side.front.car")
            )
            #expect(track.liveInterval == start...end)
            #expect(track.nodePositions == [0, 0.2, 1])
            #expect(track.position == fraction)
            #expect(track.nextIndex == next)
        }
        #expect(itinerary(at: 60).liveInterval == nil)
        #expect(itinerary(at: 60).position == 0.75)
    }

    @Test func liveMarkerAndTimerUseTheSameSpan() {
        for width in [CGFloat(0), 16, 96, 320] {
            for aligned in [false, true] {
                let layout = MilestoneTrackLayout(width: width, nodePositions: [0, 1],
                                                  alignedToColumns: aligned, endpointInset: 11)
                let inset = aligned ? width / 4 : min(11, width / 2)
                #expect(layout.span == width - 2 * inset)
                #expect(layout.x(at: 0) == layout.nodeX(0))
                #expect(layout.x(at: 1) == layout.nodeX(1))
                #expect(layout.x(at: 0.25) == inset + layout.span / 4)
                #expect(layout.x(at: 0.5) == width / 2)
            }
        }
    }

    @Test func countdownRoundsUpAndEndsAtZero() {
        let track = itinerary(at: 10)
        #expect(track.countdown(.milliseconds(1)).countdownMinutes == 1)
        #expect(track.countdown(.seconds(60)).countdownMinutes == 1)
        #expect(track.countdown(.seconds(3_599)).countdownMinutes == 60)
        #expect(track.countdown(.seconds(3_600) + .milliseconds(1)).countdownMinutes == 61)
        #expect(track.countdown(.seconds(134 * 60)).countdownMinutes == 134)
        #expect(track.countdown(.zero).countdownMinutes == nil)
        #expect(track.countdown(.seconds(-3)).countdownMinutes == nil)
    }

    @Test func timedProgressStopsAtBothEndpoints() {
        for minute in [-10.0, 0] {
            #expect(itinerary(at: minute).position == 0)
            #expect(itinerary(at: minute).progress == 0)
        }
        for minute in [100.0, 110] {
            #expect(itinerary(at: minute).position == 1)
            #expect(itinerary(at: minute).progress == 1)
        }
    }

    @Test func nextMilestoneFollowsTheClockInBothDirections() {
        #expect(itinerary(at: -1).nextIndex == 0)
        #expect(itinerary(at: 0).nextIndex == 1)
        #expect(itinerary(at: 20).nextIndex == 2)
        #expect(itinerary(at: 100).nextIndex == nil)
        #expect(itinerary(at: 99.99).nextIndex == 2)
        #expect(itinerary(at: 19.99).nextIndex == 1)
    }

    @Test func markerClearsBothEndpointRings() {
        let clearance: CGFloat = 28 / 2 + 10 / 2
        for positions in [[0.0, 1], [0, 0.15, 0.3, 1]] {
            let layout = MilestoneTrackLayout(width: 320, nodePositions: positions, alignedToColumns: positions.count > 2)
            let start = layout.markerX(at: 0)
            let nearFinish = layout.markerX(at: 1.0.nextDown)
            #expect(start - layout.nodeX(0) >= clearance)
            #expect(layout.nodeX(positions.count - 1) - nearFinish >= clearance)
            #expect(start < nearFinish)
        }
    }

    @Test func markerMeetsEachIntermediateColumn() {
        let positions = [0, 1.0 / 3, 2.0 / 3, 1]
        let layout = MilestoneTrackLayout(width: 320, nodePositions: positions, alignedToColumns: true)
        for index in 1...2 {
            let center = layout.nodeX(index)
            #expect(center == CGFloat(index * 80 + 40))
            #expect(abs(layout.markerX(at: Double(index) / 3) - center) < 0.001)
        }
        let labels = MilestoneLabelLayout(nodePositions: positions, minimumWidth: 56)
        #expect(labels.columns(width: 320).guideHeight == 0)
    }

    @Test func crowdedLabelsSpreadWithoutMovingTheFlightMilestones() {
        let positions = [0, 30.0 / 195, 60.0 / 195, 1]
        let layout = MilestoneTrackLayout(width: 320, nodePositions: positions, alignedToColumns: true)
        let labels = MilestoneLabelLayout(nodePositions: positions, minimumWidth: 56).columns(width: 320)
        #expect(labels.guideHeight > 0)
        #expect(labels.centers[0] >= labels.width / 2)
        #expect(labels.centers[3] <= 320 - labels.width / 2)
        for i in 1...3 {
            #expect(labels.centers[i] - labels.centers[i - 1] >= labels.width - 0.001)
            #expect(abs(labels.nodes[i] - (40 + positions[i] * 240)) < 0.001)
        }
        for i in 1...2 {
            #expect(abs(layout.markerX(at: positions[i]) - labels.nodes[i]) < 0.001)
        }
    }

    @Test func markerMovesForwardWithinTheTrackEvenWhenSpaceIsTight() {
        for width in [CGFloat(0), 24, 64, 320] {
            let layout = MilestoneTrackLayout(width: width, nodePositions: [0, 0.01, 0.99, 1], alignedToColumns: true)
            var previous = layout.nodeX(0)
            #expect(previous >= 0)
            #expect(layout.nodeX(3) <= width)
            for step in 0...60 {
                let x = layout.markerX(at: Double(step) / 60)
                #expect(x >= previous)
                #expect(x <= layout.nodeX(3))
                previous = x
            }
        }
    }

    private func itinerary(at minute: Double, spacing: MilestoneProgress.Spacing = .equal) -> MilestoneProgress {
        func date(_ minute: Double) -> Date { Date(timeIntervalSinceReferenceDate: minute * 60) }

        return MilestoneProgress(
            milestones: [
                .init(Text("Bag drop closes"), at: date(0)),
                .init(Text("Boarding"), at: date(20)),
                .init(Text("Arrival"), at: date(100))
            ],
            currentTime: date(minute),
            spacing: spacing,
            marker: Image(systemName: "airplane")
        )
    }
}

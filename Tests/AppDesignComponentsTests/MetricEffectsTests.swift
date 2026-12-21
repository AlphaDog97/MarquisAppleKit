import SwiftUI
import Testing
@testable import AppDesignComponents

@MainActor
@Test("Chart selection clamps the drag to the visible bars and mirrors in RTL")
func barChartSelection() {
    struct Sample: Identifiable {
        let id: Int
    }

    func chart(count: Int) -> SelectableBarChart<Sample> {
        SelectableBarChart(
            samples: (0..<count).map { Sample(id: $0) },
            selection: .constant(nil),
            value: { Double($0.id) },
            label: { Text($0.id, format: .number) }
        )
    }

    let bars = chart(count: 4)
    #expect(bars.sampleIndex(at: -10, width: 100, direction: .leftToRight) == 0)
    #expect(bars.sampleIndex(at: 25, width: 100, direction: .leftToRight) == 1)
    #expect(bars.sampleIndex(at: 100, width: 100, direction: .leftToRight) == 3)
    #expect(bars.sampleIndex(at: 12, width: 100, direction: .rightToLeft) == 3)
    #expect(bars.sampleIndex(at: 110, width: 100, direction: .rightToLeft) == 0)
    #expect(bars.sampleIndex(at: 0, width: 0, direction: .leftToRight) == nil)
    #expect(chart(count: 0).sampleIndex(at: 50, width: 100, direction: .leftToRight) == nil)
}

@MainActor
@Test("Segmented progress clamps its fraction and applies the highest reached color threshold")
func segmentedProgressThresholds() {
    func bar(_ progress: Double) -> SegmentedProgressBar {
        SegmentedProgressBar(
            progress: progress,
            segments: 8,
            tint: .orange,
            thresholds: [0.4: .yellow, 0.6: .mint]
        )
    }

    #expect(bar(-0.5).progress == 0)
    #expect(bar(.nan).progress == 0)
    #expect(bar(0.39).fillColor == .orange)
    #expect(bar(0.4).fillColor == .yellow)
    #expect(bar(0.6).fillColor == .mint)
    #expect(bar(1.5).progress == 1)
}

@MainActor
@Test("An intensity threshold belongs to the higher zone")
func intensityZoneBoundaries() {
    func zone(_ value: Int) -> Int {
        IntensityZoneGauge(value: value, unit: Text("BPM"), thresholds: [110, 135, 165, 180]).activeZone
    }

    #expect(zone(80) == 1)
    #expect(zone(110) == 2)
    #expect(zone(164) == 3)
    #expect(zone(165) == 4)
    #expect(zone(190) == 5)
}

@MainActor
@Test("Caller-resolved zone is preserved even when the displayed value rounds across a threshold")
func suppliedIntensityZone() {
    // Two real samples may round to the same integer while belonging to different zones.
    let below = IntensityZoneGauge(value: 135, unit: Text("BPM"), activeZone: 2, zoneCount: 5)
    let above = IntensityZoneGauge(value: 135, unit: Text("BPM"), activeZone: 3, zoneCount: 5)
    #expect(below.activeZone == 2)
    #expect(above.activeZone == 3)

    let last = IntensityZoneGauge(value: 190, unit: Text("BPM"), activeZone: 5, zoneCount: 5)
    #expect(last.activeZone == 5)
}

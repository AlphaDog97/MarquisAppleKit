import SwiftUI
import Testing
@testable import AppDesignComponents

@MainActor
struct MeasurementRulerTests {
    @MainActor
    private final class Draft {
        var value: Int?

        var binding: Binding<Int?> {
            Binding(get: { self.value }, set: { self.value = $0 })
        }
    }

    @Test
    func restingAnchorDoesNotWriteToAnEmptyField() {
        let draft = Draft()
        let control = MeasurementRuler(
            selection: draft.binding,
            in: 0...1_000,
            anchor: 125,
            feedbackEnabled: false,
            accessibilityLabel: Text("Reading"),
            accessibilityValue: Text("Empty")
        ) { tick in
            Text(Double(tick) / 10, format: .number)
        }
        _ = control.body
        #expect(draft.value == nil)
    }

    @Test
    func dragSnapsToOneTickAndClampsBothEndpoints() {
        let scale = RulerScale(bounds: -10...50, spacing: 8, reversed: false)
        #expect(scale.tick(from: 15, distance: 3.9) == 15)
        #expect(scale.tick(from: 15, distance: 4) == 16)
        #expect(scale.tick(from: 15, distance: -4) == 14)
        #expect(scale.tick(from: 15, distance: -800) == -10)
        #expect(scale.tick(from: 15, distance: 800) == 50)
        #expect(scale.shifted(15, by: .max) == 50)
    }

    @Test
    func mirroredLabelsAndTapPositionsSelectTheSameTick() {
        let layout = RulerTickLayout(length: 301, spacing: 8, currentTick: 700)
        for mirrored in [true, false] {
            let scale = RulerScale(bounds: 0...1_000, spacing: 8, reversed: mirrored)
            for index in 682...718 {
                let x = layout.position(of: Double(index), reversed: mirrored)
                #expect(scale.tick(from: 700, distance: x - layout.center) == index)
            }
        }
    }

    @Test
    func altitudeKeepsTheSameVerticalScaleAtFractionalReadings() {
        let layout = RulerTickLayout(length: 256, spacing: 5.5, currentTick: 101.5)
        #expect(layout.firstTick == 78)
        #expect(layout.count == 48)
        #expect(layout.position(of: 102, reversed: true) == 125.25)
        #expect(layout.position(of: 101, reversed: true) == 130.75)
    }
}

import Testing
import AppDesignComponents

struct BodyMapTransitionTests {
    @Test
    func publicTransitionStaysInsideItsObservedEndpoints() {
        let start = BodyMapMorphology(waist: 0.94, upperArms: 1.06)
        let end = BodyMapMorphology(waist: 1.06, upperArms: 0.94)
        let middle = end.interpolated(from: start, progress: 0.5)
        #expect(abs(middle.waist - 1) < 0.000_001)
        #expect(abs(middle.upperArms - 1) < 0.000_001)
        #expect(middle.thighs == 1)
        #expect(end.interpolated(from: start, progress: -1) == start)
        #expect(end.interpolated(from: start, progress: 2) == end)
    }
}

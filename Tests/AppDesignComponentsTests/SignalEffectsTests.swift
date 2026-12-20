import Testing
@testable import AppDesignComponents

@Test("A bearing stays on the dial across full turns and negative angles")
func normalizeBearing() {
    #expect(BearingRotation.normalized(-450) == 270)
    #expect(BearingRotation.normalized(360) == 0)
    #expect(BearingRotation.normalized(721) == 1)
    #expect(BearingRotation.normalized(.infinity) == 0)
    #expect(BearingRotation.normalized(.nan) == 0)
}

@Test("The bearing marker crosses north on the short arc")
func shortestBearingTurn() {
    #expect(BearingRotation.shortestTurn(from: 350, to: 10) == 20)
    #expect(BearingRotation.shortestTurn(from: 10, to: 350) == -20)
    #expect(BearingRotation.shortestTurn(from: 180, to: 0) == 180)
}

@Test("Voice amplitude remains in range")
func voiceAmplitudeBounds() {
    #expect(VoiceActivityIndicator.Phase.listening(level: -0.5).intensity == 0)
    #expect(VoiceActivityIndicator.Phase.listening(level: 0.4).intensity == 0.4)
    #expect(VoiceActivityIndicator.Phase.listening(level: 1.2).intensity == 1)
    #expect(VoiceActivityIndicator.Phase.listening(level: .nan).intensity == 0)
    #expect(VoiceActivityIndicator.Phase.listening(level: .infinity).intensity == 1)
    #expect(VoiceActivityIndicator.Phase.listening(level: -.infinity).intensity == 0)
}

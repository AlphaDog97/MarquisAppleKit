import AppDesignComponents
import SwiftUI

struct AltitudeDemo: View {
    var isThumbnail = false
    var isVisible = true

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isPlaying = true
    @State private var sampleIndex = 0

    private static let samples: [(meters: Int, hold: Duration)] = [
        (2824, .milliseconds(780)),
        (2820, .milliseconds(240)),
        (2817, .milliseconds(240)),
        (2814, .milliseconds(620)),
        (2817, .milliseconds(300)),
        (2820, .milliseconds(300))
    ]

    var body: some View {
        let shouldPlay = isPlaying && isVisible && scenePhase == .active && !(isThumbnail && reduceMotion)
        let card = AltitudeCard(meters: Self.samples[sampleIndex].meters, dailyChange: 312)

        Group {
            if isThumbnail {
                card
            } else {
                ScrollView {
                    VStack(spacing: 20) {
                        card

                        Button(isPlaying ? "Pause" : "Play", systemImage: isPlaying ? "pause.fill" : "play.fill") {
                            isPlaying.toggle()
                        }
                        .buttonStyle(.bordered)
                    }
                    .frame(maxWidth: 264)
                    .padding(20)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .task(id: shouldPlay) {
            guard shouldPlay else { return }

            do {
                while true {
                    try await Task.sleep(for: Self.samples[sampleIndex].hold)
                    try Task.checkCancellation()
                    sampleIndex = (sampleIndex + 1) % Self.samples.count
                }
            } catch {
                // Cancelling playback keeps the current sample on screen.
            }
        }
    }
}

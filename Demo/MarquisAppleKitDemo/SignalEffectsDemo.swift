import AppDesignComponents
import SwiftUI

struct SignalEffectsDemo: View {
    enum Effect { case bearing, captions, voiceActivity }
    private enum VoiceMode { case idle, listening, processing }

    let effect: Effect
    let isThumbnail: Bool
    let isVisible: Bool

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var degrees = 218.0
    @State private var meters = 62.0
    @State private var turn = 1
    @State private var characters = 15
    @State private var isPaused = false
    @State private var mode = VoiceMode.listening
    @State private var level = 0.72

    private let accent = Color(red: 1, green: 0.35, blue: 0.13)
    private static let turns = [
        LiveCaptions.Turn(speaker: "Divan", text: "So we ship the beta on Friday?"),
        LiveCaptions.Turn(speaker: "You", text: "Only if QA signs off by Thursday noon."),
        LiveCaptions.Turn(speaker: "Divan", text: "I’ll check with Mia after lunch."),
        LiveCaptions.Turn(speaker: "You", text: "Great, let’s review the plan then.")
    ]

    var body: some View {
        let autoplay = isVisible && scenePhase == .active && !reduceMotion && !isPaused
            && (isThumbnail || effect == .captions)
        VStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                switch effect {
                case .bearing:
                    Text("Parked 2h ago").foregroundStyle(.secondary)
                    BearingDistanceIndicator(bearing: .degrees(degrees), distanceMeters: Int(meters), tint: accent)
                        .frame(minHeight: 210)
                    Text("Level P2 · \(Int(degrees))°").foregroundStyle(.secondary)
                case .captions:
                    captions
                case .voiceActivity:
                    voiceActivity
                }
            }
            .frame(maxWidth: .infinity, minHeight: 266, alignment: .topLeading)
            .padding(20)
            .background(Color(red: 0.082, green: 0.075, blue: 0.086), in: .rect(cornerRadius: 25))
            .environment(\.colorScheme, .dark)

            if !isThumbnail {
                controls
            }
        }
        .frame(maxWidth: 340)
        .task(id: autoplay) {
            guard autoplay else { return }
            do {
                while !Task.isCancelled {
                    try await playSample()
                }
            } catch {
                // Leaving the catalog or pausing cancels the current sample.
            }
        }
    }

    private var captions: some View {
        let previous = Self.turns[(turn + Self.turns.count - 1) % Self.turns.count]
        let current = Self.turns[turn]
        return VStack(alignment: .leading, spacing: 24) {
            HStack(spacing: 6) {
                Circle().fill(accent).frame(width: 8, height: 8)
                Text("Live captions").foregroundStyle(.secondary)
            }
            LiveCaptions(
                previous: previous,
                partial: .init(
                    speaker: current.speaker,
                    text: reduceMotion ? current.text : String(current.text.prefix(characters))
                ),
                tint: accent
            )
        }
    }

    private var voiceActivity: some View {
        VStack(spacing: 10) {
            VoiceActivityIndicator(phase: isVisible ? phase : .idle, tint: accent)
                .frame(height: 160)
            switch mode {
            case .idle:
                Text("Idle").foregroundStyle(.secondary)
                Text("Ready when you are").font(.title3.bold())
            case .listening:
                Text("Listening…").foregroundStyle(.secondary)
                Text("What’s on my calendar?").font(.title3.bold())
            case .processing:
                Text("Processing…").foregroundStyle(.secondary)
                Text("Checking your calendar").font(.title3.bold())
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    private var phase: VoiceActivityIndicator.Phase {
        switch mode {
        case .idle: .idle
        case .listening: .listening(level: level)
        case .processing: .processing
        }
    }

    @ViewBuilder
    private var controls: some View {
        switch effect {
        case .bearing:
            VStack(alignment: .leading) {
                Text("Bearing")
                Slider(value: $degrees, in: 0...359, step: 1) { Text("Bearing") }
                Text("Distance")
                Slider(value: $meters, in: 0...250, step: 1) { Text("Distance") }
            }
        case .captions:
            HStack {
                if !reduceMotion {
                    Button(isPaused ? "Resume" : "Pause") { isPaused.toggle() }
                }
                Button("Next line") {
                    isPaused = true
                    nextLine()
                    characters = Self.turns[turn].text.count
                }
            }
            .buttonStyle(.bordered)
        case .voiceActivity:
            Picker("Voice activity", selection: $mode) {
                Text("Idle").tag(VoiceMode.idle)
                Text("Listening").tag(VoiceMode.listening)
                Text("Processing").tag(VoiceMode.processing)
            }
            .pickerStyle(.segmented)
            if mode == .listening {
                VStack(alignment: .leading) {
                    Text("Input level")
                    Slider(value: $level, in: 0...1) { Text("Input level") }
                }
            }
        }
    }

    private func nextLine() {
        turn = (turn + 1) % Self.turns.count
        characters = 0
    }

    private func playSample() async throws {
        switch effect {
        case .bearing:
            for (angle, distance) in [(125.0, 86.0), (29.0, 120.0), (352.0, 104.0), (218.0, 62.0)] {
                try await Task.sleep(for: .milliseconds(1_100))
                try Task.checkCancellation()
                degrees = angle
                meters = distance
            }
        case .captions:
            if characters < Self.turns[turn].text.count {
                try await Task.sleep(for: .milliseconds(72))
                try Task.checkCancellation()
                characters += 1
            } else {
                try await Task.sleep(for: .milliseconds(1_300))
                try Task.checkCancellation()
                nextLine()
            }
        case .voiceActivity:
            mode = .listening
            for index in 0..<32 {
                try await Task.sleep(for: .milliseconds(95))
                try Task.checkCancellation()
                level = 0.55 + 0.38 * sin(Double(index) * 1.2)
            }
            mode = .processing
            try await Task.sleep(for: .milliseconds(1_200))
            try Task.checkCancellation()
            mode = .idle
            try await Task.sleep(for: .milliseconds(800))
        }
    }
}

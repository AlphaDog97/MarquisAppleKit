import SwiftUI

public enum CompanionPlayback: Equatable, Sendable {
    /// Display the expression's key pose without starting a clock.
    case still
    /// Play once and settle into a lower-frequency idle animation.
    case reaction
    /// Keep performing the expression until it changes.
    case live
}

public extension EnvironmentValues {
    /// A host preference. Reduce Motion and an inactive scene always suspend playback.
    @Entry var companionMotionEnabled: Bool = true
}

/// Animates an expression in the available bounds. Apply a square frame for a portrait.
public struct CompanionPlayer: View {
    private let renderer: any CompanionRenderer
    private let expression: CompanionExpression
    private let playback: CompanionPlayback
    private let intensity: CompanionIntensity
    private var pressed = false
    private var gaze: CGPoint?
    private var tapWink = false

    public init(
        renderer: any CompanionRenderer = CompanionFace(),
        expression: CompanionExpression,
        playback: CompanionPlayback = .reaction,
        intensity: CompanionIntensity = .exaggerated
    ) {
        self.renderer = renderer
        self.expression = expression
        self.playback = playback
        self.intensity = intensity
    }

    init(
        renderer: any CompanionRenderer, expression: CompanionExpression, playback: CompanionPlayback,
        intensity: CompanionIntensity, pressed: Bool, gaze: CGPoint?, tapWink: Bool
    ) {
        self.init(renderer: renderer, expression: expression, playback: playback, intensity: intensity)
        self.pressed = pressed
        self.gaze = gaze
        self.tapWink = tapWink
    }

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.companionMotionEnabled) private var motionEnabled
    @State private var visible = true
    @State private var performance: Performance?

    private struct Cue: Equatable {
        let expression: CompanionExpression
        let playback: CompanionPlayback
        let intensity: CompanionIntensity
        let pressed: Bool
        let tapWink: Bool

        var still: CompanionSticker { CompanionSticker(expression, intensity: intensity) }
    }

    private struct Performance {
        let cue: Cue
        let start: Date
        let previous: CompanionSticker?
        var idling = false

        func frame(at date: Date, gaze: CGPoint?) -> CompanionSticker {
            let t = max(0, date.timeIntervalSince(start))
            let pose = cue.playback == .reaction
                ? CompanionSticker(reaction: cue.expression, elapsed: t, intensity: cue.intensity)
                : CompanionSticker(cue.expression, intensity: cue.intensity,
                                   elapsed: t + (cue.tapWink ? 1.03 : 0), gaze: gaze, pressed: cue.pressed)
            if let previous, t < 0.19 {
                let x = t / 0.19
                return pose.transitioning(from: previous, progress: x * x * (3 - 2 * x))
            }
            return pose
        }
    }

    public var body: some View {
        let animate = motionEnabled && !reduceMotion && visible && scenePhase == .active
        let cue = Cue(expression: expression, playback: animate ? playback : .still,
                      intensity: intensity, pressed: pressed, tapWink: tapWink)
        trackVisibility {
            ZStack {
                if let performance, cue.playback != .still {
                    TimelineView(.animation(minimumInterval: 1.0 / (performance.idling ? 12 : 30))) { tick in
                        CompanionArtwork(renderer: renderer, frame: performance.frame(at: tick.date, gaze: gaze))
                    }
                } else {
                    CompanionArtwork(renderer: renderer, frame: cue.still)
                }
            }
        }
        .task(id: cue) {
            guard cue.playback != .still else {
                performance = nil
                return
            }
            let now = Date()
            let previous = performance?.frame(at: now, gaze: gaze)
            performance = Performance(cue: cue, start: now, previous: previous)
            if cue.playback == .reaction {
                try? await Task.sleep(for: .seconds(CompanionSticker.reactionDuration))
                if !Task.isCancelled { performance?.idling = true }
            }
        }
        .onDisappear { performance = nil }
    }

    @ViewBuilder
    private func trackVisibility<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        if #available(iOS 18, macOS 15, watchOS 11, tvOS 18, visionOS 2, *) {
            content().onScrollVisibilityChange(threshold: 0.05) { visible = $0 }
        } else {
            content()
        }
    }
}

/// Draws one supplied frame using the current color scheme, without an animation clock.
public struct CompanionArtwork: View {
    @Environment(\.colorScheme) private var colorScheme
    private let renderer: any CompanionRenderer
    private let frame: CompanionSticker

    public init(renderer: any CompanionRenderer = CompanionFace(), frame: CompanionSticker) {
        self.renderer = renderer
        self.frame = frame
    }

    public var body: some View {
        let dark = colorScheme == .dark
        Canvas { context, size in
            context.withCGContext { frame.draw(in: $0, size: size, dark: dark, renderer: renderer) }
        }
    }
}

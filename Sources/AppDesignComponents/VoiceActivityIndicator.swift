import SwiftUI

/// A particle halo driven by the caller's voice input state.
public struct VoiceActivityIndicator: View {
    public enum Phase: Equatable, Sendable {
        case idle
        /// Supply the current amplitude on a linear scale from zero to one.
        case listening(level: Double)
        case processing

        var intensity: Double {
            switch self {
            case .idle: 0
            case .listening(let level): level.isNaN ? 0 : min(max(level, 0), 1)
            case .processing: 0.55
            }
        }
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    private let phase: Phase
    private let tint: Color
    private let animates: Bool
    private let statusLabel: ((Phase) -> Text)?

    public init(
        phase: Phase,
        tint: Color = .accentColor,
        animates: Bool = true,
        statusLabel: ((Phase) -> Text)? = nil
    ) {
        self.animates = animates
        self.statusLabel = statusLabel
        self.phase = phase
        self.tint = tint
    }

    public var body: some View {
        let paused = !animates || phase == .idle || reduceMotion || scenePhase != .active
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: paused)) { timeline in
            let time = paused ? 0 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let scale = min(size.width, size.height) / 200
                context.translateBy(x: size.width / 2, y: size.height / 2)
                context.scaleBy(x: scale, y: scale)

                let intensity = phase.intensity
                let core = 22 + 12 * intensity
                let glow = Gradient(colors: [tint.opacity(0.4), tint.opacity(0)])
                context.fill(
                    Self.dot(radius: 78),
                    with: .radialGradient(glow, center: .zero, startRadius: 0, endRadius: 78)
                )
                context.fill(Self.dot(radius: core), with: .color(tint))

                for ring in 0..<3 {
                    let count = 12 + ring * 8
                    let direction = ring.isMultiple(of: 2) ? 1.0 : -1.0
                    let speed = phase == .processing ? 1.9 : 0.28
                    let radius = 42 + Double(ring) * 20
                    let size = 5.2 - Double(ring) * 1.8
                    for index in 0..<count {
                        let angle = 2 * Double.pi * Double(index) / Double(count)
                        let wave = sin(angle * 3 + time * 5 + Double(ring))
                        let distance = radius + (7 + wave * 6) * intensity
                        let rotation = angle + time * direction * speed
                        var particle = context
                        particle.translateBy(x: cos(rotation) * distance, y: sin(rotation) * distance)
                        particle.opacity = 0.42 + 0.23 * (wave + 1)
                        particle.fill(Self.dot(radius: size * (0.7 + intensity)), with: .color(tint))
                    }
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(statusLabel?(phase) ?? accessibilityStatus)
    }

    private var accessibilityStatus: Text {
        switch phase {
        case .idle: Text("Idle")
        case .listening: Text("Listening")
        case .processing: Text("Processing")
        }
    }

    nonisolated private static func dot(radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: -radius, y: -radius, width: 2 * radius, height: 2 * radius))
    }
}

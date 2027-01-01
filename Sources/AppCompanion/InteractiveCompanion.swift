import SwiftUI

public enum CompanionInteraction: CaseIterable, Sendable {
    case tap, caught, tease, laugh
}

/// A standalone expression with tap sequences, hold reactions and drag-to-look.
/// Use CompanionPlayer for decorative artwork inside buttons and status rows.
public struct InteractiveCompanion: View {
    /// The host supplies localized VoiceOver text, including the current expression.
    public struct Labels {
        let name: Text
        let hint: Text
        let caught: Text
        let tease: Text
        let laugh: Text
        let expression: (CompanionExpression) -> Text

        public init(
            name: Text, hint: Text, caught: Text, tease: Text, laugh: Text,
            expression: @escaping (CompanionExpression) -> Text
        ) {
            self.name = name
            self.hint = hint
            self.caught = caught
            self.tease = tease
            self.laugh = laugh
            self.expression = expression
        }
    }

    private let renderer: any CompanionRenderer
    private let expression: CompanionExpression
    private let size: CGFloat
    private let playback: CompanionPlayback
    private let intensity: CompanionIntensity
    private let poses: (CompanionInteraction) -> (first: CompanionExpression, then: CompanionExpression?)
    private let labels: Labels
    private let onInteraction: ((CompanionInteraction) -> Void)?
    private let longPress: (title: Text, action: () -> Void)?

    @State private var response: Response?
    @GestureState private var isTouching = false
    @State private var touch: Touch?
    @State private var holding = false

    /// When supplied, the long-press action also appears in VoiceOver's actions menu.
    public init(
        renderer: any CompanionRenderer = CompanionFace(),
        expression: CompanionExpression,
        size: CGFloat,
        playback: CompanionPlayback = .reaction,
        intensity: CompanionIntensity = .exaggerated,
        poses: @escaping (CompanionInteraction) -> (first: CompanionExpression, then: CompanionExpression?),
        labels: Labels,
        onInteraction: ((CompanionInteraction) -> Void)? = nil,
        longPress: (title: Text, action: () -> Void)? = nil
    ) {
        self.renderer = renderer
        self.expression = expression
        self.size = size
        self.playback = playback
        self.intensity = intensity
        self.poses = poses
        self.labels = labels
        self.onInteraction = onInteraction
        self.longPress = longPress
    }

    public var body: some View {
        let tracking = touch?.tracking == true
        let pressed = holding && isTouching && !tracking
        let heldPose: CompanionExpression = longPress == nil ? .giggling : .listening
        let current = tracking ? .listening : pressed ? heldPose : response?.expression ?? expression
        let playing = (playback == .reaction || onInteraction != nil) && (tracking || pressed || response != nil)
        CompanionPlayer(
            renderer: renderer, expression: current, playback: playing ? .live : playback,
            intensity: intensity, pressed: pressed, gaze: tracking ? touch?.gaze : nil, tapWink: response?.expression == .wink
        )
            .frame(width: size, height: size)
            .contentShape(Circle())
            .simultaneousGesture(interaction)
            .onChange(of: isTouching) { _, active in
                if !active { touch = nil }
            }
            .task(id: tracking ? nil : touch?.start) {
                holding = false
                guard let start = touch?.start, !tracking else { return }
                do {
                    try await Task.sleep(for: .milliseconds(280))
                    holding = true
                    guard let longPress else { return }
                    try await Task.sleep(for: .milliseconds(220))
                    guard isTouching, touch?.start == start, touch?.tracking == false else { return }
                    touch?.handled = true
                    longPress.action()
                } catch {
                    // Releasing, dragging or leaving the page cancels the hold.
                }
            }
            .task(id: response) {
                guard let response else { return }
                try? await Task.sleep(for: response.duration)
                if !Task.isCancelled && self.response == response { self.response = response.next }
            }
            .onChange(of: expression) {
                // A reply from the same tap must not cut off the wink or double-tap window.
                if onInteraction == nil { response = nil }
            }
            .onDisappear {
                touch = nil
                holding = false
                response = nil
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(labels.name)
            .accessibilityValue(labels.expression(current))
            .accessibilityHint(labels.hint)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { tap(at: .now) }
            .accessibilityActions {
                if let longPress {
                    Button(action: longPress.action) { longPress.title }
                }
            }
            .accessibilityAction(named: labels.caught) { respond(.caught) }
            .accessibilityAction(named: labels.tease) { respond(.tease) }
            .accessibilityAction(named: labels.laugh) { respond(.laugh) }
    }

    private struct Touch {
        let start: Date
        var tracking = false
        var handled = false
        var gaze = CGPoint.zero
    }

    private var interaction: some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($isTouching) { _, active, _ in active = true }
            .onChanged { value in
                var contact = touch ?? Touch(start: value.time)
                let delta = value.translation
                contact.tracking = contact.tracking || hypot(delta.width, delta.height) > 11
                contact.gaze = CGPoint(x: value.location.x * 2 / size - 1, y: value.location.y * 2 / size - 1)
                touch = contact
            }
            .onEnded { value in
                defer { self.touch = nil }
                guard let touch, !touch.tracking, !touch.handled else { return }
                if value.time.timeIntervalSince(touch.start) >= 0.28 {
                    respond(.laugh)
                } else {
                    tap(at: value.time)
                }
            }
    }

    private func tap(at date: Date) {
        if let response, response.interaction == .tap, date.timeIntervalSince(response.start) < 0.4 {
            respond(.caught)
        } else if response?.interaction == .caught {
            respond(.tease)
        } else {
            respond(.tap)
        }
    }

    private struct Response: Equatable {
        let start = Date()
        let interaction: CompanionInteraction
        let expression: CompanionExpression
        var followUp: CompanionExpression?

        var duration: Duration {
            if followUp != nil { return .milliseconds(interaction == .tease ? 900 : 370) }
            return .milliseconds(interaction == .tap ? 580 : 1600)
        }

        var next: Response? {
            followUp.map { Response(interaction: interaction, expression: $0) }
        }
    }

    private func respond(_ interaction: CompanionInteraction) {
        let reply = poses(interaction)
        response = Response(interaction: interaction, expression: reply.first, followUp: reply.then)
        onInteraction?(interaction)
    }
}

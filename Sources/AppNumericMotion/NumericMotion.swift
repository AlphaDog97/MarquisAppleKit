import SwiftUI

/// Timing and peak blur for changes to a formatted number.
public struct NumericMotion: Sendable {
    public let duration: Double
    public let peakBlur: CGFloat

    public init(_ duration: Double, peakBlur: CGFloat = 0) {
        precondition(duration > 0 && duration.isFinite && peakBlur >= 0 && peakBlur.isFinite)
        self.duration = duration
        self.peakBlur = peakBlur
    }

    public static let live = NumericMotion(0.16)
    public static let count = NumericMotion(0.25)

    public static let energy = NumericMotion(0.45)
    public static let metric = NumericMotion(0.42)
    public static let headline = NumericMotion(0.6, peakBlur: 0.8)
    public static let progress = NumericMotion(0.6)
    public static let sleep = NumericMotion(0.65)
    public static let load = NumericMotion(0.8, peakBlur: 1.1)
    public static let timestamp = NumericMotion(0.8)

    /// Keep the sign, separators and units in place until the first reveal.
    public static func initialDigits(for text: String) -> String {
        String(text.map { $0.isNumber ? "0" : $0 })
    }

    public static func canRoll(_ text: String, enabled: Bool, reduceMotion: Bool, dimmed: Bool) -> Bool {
        enabled && !reduceMotion && !dimmed && text.contains(where: \.isNumber)
    }

    public var animation: Animation {
        .timingCurve(0.18, 0.72, 0.24, 1, duration: duration)
    }
}

public extension View {
    /// Roll only when the formatted text changes. Supply the numeric value for automatic direction.
    /// For example, `Text(label).rollingNumber(label, value: score, motion: .headline)`.
    func rollingNumber(
        _ text: String,
        value: Double? = nil,
        motion: NumericMotion,
        countsDown: Bool = false,
        enabled: Bool = true
    ) -> some View {
        modifier(NumericRoll(
            text: text,
            value: value,
            motion: motion,
            countsDown: countsDown,
            enabled: enabled
        ))
    }

    func rollingNumber(_ number: Int?, motion: NumericMotion, enabled: Bool = true) -> some View {
        rollingNumber(
            number.map(String.init) ?? "—",
            value: number.map { Double($0) },
            motion: motion,
            enabled: enabled
        )
    }
}

private struct NumericRoll: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    #if os(watchOS) || os(iOS)
    @Environment(\.isLuminanceReduced) private var dimmed
    #else
    private let dimmed = false
    #endif

    let text: String
    let value: Double?
    let motion: NumericMotion
    let countsDown: Bool
    let enabled: Bool

    private var transition: ContentTransition {
        if let value, value.isFinite {
            return .numericText(value: value)
        }
        return .numericText(countsDown: countsDown)
    }

    func body(content: Content) -> some View {
        let animate = NumericMotion.canRoll(text, enabled: enabled, reduceMotion: reduceMotion, dimmed: dimmed)
        // Key the transition to visible precision, even when samples arrive more frequently.
        let digits = content
            .contentTransition(animate ? transition : .identity)
            .animation(animate ? motion.animation : nil, value: text)

        if motion.peakBlur > 0 && animate {
            digits.keyframeAnimator(initialValue: CGFloat.zero, trigger: text) { view, radius in
                view.blur(radius: radius)
            } keyframes: { _ in
                LinearKeyframe(motion.peakBlur, duration: motion.duration * 0.12)
                CubicKeyframe(CGFloat.zero, duration: motion.duration * 0.35)
            }
        } else {
            digits
        }
    }
}

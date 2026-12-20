import AppDesignTokens
import SwiftUI

/// An elapsed-time display driven by the caller's clock. It continues counting past the goal.
public struct ElapsedTimeProgress: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let elapsed: Duration
    private let goal: Duration
    private let label: Text
    private let tint: Color
    private let showsProgress: Bool
    private let timePattern: Duration.TimeFormatStyle.Pattern?

    public init(
        elapsed: Duration,
        goal: Duration,
        label: Text,
        tint: Color = .accentColor,
        showsProgress: Bool = true,
        timePattern: Duration.TimeFormatStyle.Pattern? = nil
    ) {
        precondition(goal > .zero)
        self.elapsed = max(.zero, elapsed)
        self.goal = goal
        self.label = label
        self.tint = tint
        self.showsProgress = showsProgress
        self.timePattern = timePattern
    }

    var progress: Double { min(elapsed / goal, 1) }

    public var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            RollingNumber(elapsed.components.seconds) { seconds in
                let pattern = timePattern ?? (seconds < 3_600 ? .minuteSecond : .hourMinuteSecond)
                return Text(Duration.seconds(seconds), format: .time(pattern: pattern))
            }
            .font(.system(.largeTitle, design: .rounded, weight: .bold))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            label
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if showsProgress {
                ProgressView(value: progress)
                    .progressViewStyle(.linear)
                    .tint(tint)
                    .animation(reduceMotion ? nil : AppMotion.quick, value: progress)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

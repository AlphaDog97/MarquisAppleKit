import AppDesignTokens
import SwiftUI

/// A moving image on a solid and dashed track with optional time-based milestones.
public struct MilestoneProgress: View {
    public enum Spacing: Hashable, Sendable {
        /// Every pair of consecutive milestones gets the same length.
        case equal
        /// The distance between milestones is proportional to their elapsed time.
        case proportional
    }

    public struct Step {
        let title: Text
        let subtitle: Text?

        public init(_ title: Text, subtitle: Text? = nil) {
            self.title = title
            self.subtitle = subtitle
        }
    }

    public struct Milestone {
        public let date: Date
        public let title: Text
        public let timeLabel: Text

        /// Supply a custom time label when the milestone uses a different time zone or date format.
        public init(_ title: Text, at date: Date, timeLabel: Text? = nil) {
            self.date = date
            self.title = title
            self.timeLabel = timeLabel ?? Text(date, format: .dateTime.hour().minute())
        }
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .caption) private var minimumColumnWidth: CGFloat = 56

    private let steps: [Step]
    private let marker: Image
    private var caption: Text?
    private var captionColor: Color = .secondary
    private(set) var countdownMinutes: Int64?
    private let tint: Color
    private(set) var liveInterval: ClosedRange<Date>?
    let nodePositions: [Double]
    let progress: Double
    let position: Double
    /// The first unreached step. Before a scheduled start this is the start itself.
    let nextIndex: Int?

    /// Progress is a fraction of the whole track. Each intermediate step adds an equal segment.
    public init(
        progress: Double,
        start: Step,
        intermediate: [Step] = [],
        end: Step,
        marker: Image,
        caption: Text? = nil,
        tint: Color = .accentColor
    ) {
        let fraction = progress.isNaN ? 0 : min(max(progress, 0), 1)
        self.progress = fraction
        position = fraction
        steps = [start] + intermediate + [end]
        let last = intermediate.count + 1
        nodePositions = (0...last).map { Double($0) / Double(last) }
        nextIndex = nodePositions.firstIndex { $0 > fraction }
        self.marker = marker
        self.caption = caption
        self.tint = tint
    }

    /// Pass at least two milestones in strictly increasing time order. The caller drives the clock.
    /// The marker moves at the rate of the current segment. VoiceOver reports total elapsed time as a percentage.
    public init(
        milestones: [Milestone],
        currentTime: Date,
        spacing: Spacing = .equal,
        marker: Image,
        caption: Text? = nil,
        tint: Color = .accentColor
    ) {
        precondition(milestones.count >= 2, "At least two milestones are required.")
        precondition(zip(milestones, milestones.dropFirst()).allSatisfy { $0.date < $1.date },
                     "Milestone dates must be strictly increasing.")
        let start = milestones[0].date
        let end = milestones[milestones.count - 1].date
        let time = min(max(currentTime, start), end)
        let duration = end.timeIntervalSince(start)
        progress = time.timeIntervalSince(start) / duration

        nextIndex = milestones.firstIndex { $0.date > currentTime }
        switch spacing {
        case .equal:
            let last = Double(milestones.count - 1)
            nodePositions = milestones.indices.map { Double($0) / last }
            if let next = nextIndex, next > 0 {
                let previous = milestones[next - 1].date
                let fraction = time.timeIntervalSince(previous) / milestones[next].date.timeIntervalSince(previous)
                position = (Double(next - 1) + fraction) / last
            } else {
                position = progress
            }
        case .proportional:
            nodePositions = milestones.map { $0.date.timeIntervalSince(start) / duration }
            position = progress
        }

        steps = milestones.map { Step($0.timeLabel, subtitle: $0.title) }
        self.marker = marker
        self.caption = caption
        self.tint = tint
    }

    /// A system-driven track for Live Activities. Nodes use their actual elapsed-time fractions.
    /// The marker and the highlighted step reflect the snapshot, while the line advances independently.
    public init(
        liveActivityMilestones milestones: [Milestone],
        snapshotTime: Date = .now,
        marker: Image,
        caption: Text? = nil,
        tint: Color = .accentColor
    ) {
        self.init(milestones: milestones, currentTime: snapshotTime, spacing: .proportional,
                  marker: marker, caption: caption, tint: tint)
        liveInterval = milestones[0].date...milestones[milestones.count - 1].date
    }

    /// Shows the remaining duration while positive, rounding up to the next whole minute.
    /// The original caption is shown when the countdown expires.
    public func countdown(
        _ remaining: Duration,
        color: Color = .secondary,
        label: (Text) -> Text = { $0 }
    ) -> Self {
        guard remaining > .zero else { return self }
        let parts = remaining.components
        let minutes = parts.seconds / 60 + (parts.seconds % 60 != 0 || parts.attoseconds != 0 ? 1 : 0)
        var result = self
        result.countdownMinutes = minutes
        result.captionColor = color
        result.caption = label(Text(
            remaining,
            format: .units(allowed: [.hours, .minutes], width: minutes >= 60 ? .narrow : .abbreviated,
                           fractionalPart: .hide(rounded: .up))
        ))
        return result
    }

    public var body: some View {
        if liveInterval != nil {
            // Let the system expose the timer's value instead of a percentage frozen at render time.
            content.accessibilityElement(children: .contain)
        } else {
            content
                .accessibilityElement(children: .combine)
                .accessibilityValue(Text(progress, format: .percent.precision(.fractionLength(0))))
        }
    }

    private var content: some View {
        ViewThatFits(in: .horizontal) {
            if steps.count == 2 {
                HStack(spacing: AppSpacing.small) {
                    endpoint(steps[0], alignment: .leading)
                    track(alignedToColumns: false)
                        .frame(minWidth: 96)
                    endpoint(steps[1], alignment: .trailing)
                }
            }

            VStack(spacing: AppSpacing.extraSmall) {
                track(alignedToColumns: true)
                stepLabels
            }
        }
    }

    private func endpoint(_ step: Step, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: AppSpacing.medium) {
            step.title.font(.title2)
            step.subtitle?.font(.subheadline).foregroundStyle(.secondary)
        }
        .fixedSize()
    }

    private func track(alignedToColumns: Bool) -> some View {
        VStack(spacing: AppSpacing.extraSmall) {
            caption?
                .font(.footnote)
                .monospacedDigit()
                .foregroundStyle(captionColor)
                .multilineTextAlignment(.center)
                .contentTransition(countdownMinutes.map { .numericText(value: Double($0)) } ?? .identity)
                .animation(AppMotion.quick, value: countdownMinutes)
            if let liveInterval {
                MilestoneActivityTrack(
                    interval: liveInterval,
                    label: Text("\(steps[0].title) – \(steps[steps.count - 1].title)"),
                    position: position,
                    nodePositions: nodePositions,
                    alignedToColumns: alignedToColumns,
                    marker: marker,
                    tint: tint
                )
            } else {
                MilestoneTrack(
                    position: position,
                    nodePositions: nodePositions,
                    nextIndex: nextIndex,
                    alignedToColumns: alignedToColumns,
                    marker: marker,
                    tint: tint
                )
                .animation(AppMotion.standard, value: progress)
                .accessibilityHidden(true)
            }
        }
        .transaction { transaction in
            if reduceMotion || transaction.isContinuous {
                transaction.animation = nil
                transaction.disablesAnimations = true
            }
        }
    }

    private var stepLabels: some View {
        let layout = MilestoneLabelLayout(nodePositions: nodePositions, minimumWidth: minimumColumnWidth)
        return ViewThatFits(in: .horizontal) {
            layout {
                ForEach(steps.indices, id: \.self) { index in
                    stepLabel(index, stacked: true)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 2)
                }
            }
            .background {
                GeometryReader { proxy in
                    layout.guides(width: proxy.size.width)
                        .stroke(.secondary.opacity(0.4), lineWidth: 1)
                        .layoutDirectionBehavior(.mirrors)
                }
                .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: AppSpacing.small) {
                ForEach(steps.indices, id: \.self) { index in
                    stepLabel(index, stacked: false)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func stepLabel(_ index: Int, stacked: Bool) -> some View {
        let layout = stacked
            ? AnyLayout(VStackLayout(spacing: AppSpacing.extraSmall))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        let isNext = index == nextIndex
        return layout {
            steps[index].title
                .font(stacked ? .subheadline : .body)
                .fontWeight(isNext ? .bold : .medium)
                .monospacedDigit()
                .lineLimit(stacked ? 1 : nil)
                .minimumScaleFactor(0.75)
            steps[index].subtitle?
                .font(stacked ? .caption : .body)
                .fontWeight(isNext ? .semibold : .regular)
        }
        .foregroundStyle(isNext ? tint : Color.secondary)
    }
}

/// The native timer must remain a separate view. Drawing it into a Canvas would freeze it.
private struct MilestoneActivityTrack: View {
    @Environment(\.appIconProvider) private var icon
    private let markerRadius: CGFloat = 11
    private let nodeRadius: CGFloat = 4
    let interval: ClosedRange<Date>
    let label: Text
    let position: Double
    let nodePositions: [Double]
    let alignedToColumns: Bool
    let marker: Image
    let tint: Color

    var body: some View {
        GeometryReader { proxy in
            let layout = MilestoneTrackLayout(
                width: proxy.size.width, nodePositions: nodePositions,
                alignedToColumns: alignedToColumns, endpointInset: markerRadius
            )
            let centerY = proxy.size.height - nodeRadius
            ProgressView(timerInterval: interval, countsDown: false) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .progressViewStyle(.linear)
            .accessibilityLabel(label)
            .tint(tint)
            .frame(width: layout.span)
            .position(x: proxy.size.width / 2, y: centerY)

            ForEach(nodePositions.indices, id: \.self) { index in
                Circle()
                    .strokeBorder(tint, lineWidth: 2)
                    .frame(width: nodeRadius * 2, height: nodeRadius * 2)
                    .position(x: layout.nodeX(index), y: centerY)
                    .accessibilityHidden(true)
            }

            // Keep the whole timer visible even after the fill has advanced past the last snapshot.
            let finished = position == 1
            let size = min(finished ? 18 : markerRadius * 2, layout.nodeX(0) * 2)
            let image = finished ? icon("checkmark.circle.fill", 18) : marker
            image
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .foregroundStyle(tint)
                .position(x: layout.x(at: position), y: markerRadius)
                .accessibilityHidden(true)
        }
        .frame(height: 2 * (markerRadius + nodeRadius) + 2)
    }
}

private struct MilestoneTrack: View, Animatable {
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.appIconProvider) private var icon
    private let markerSize: CGFloat = 28

    nonisolated var position: Double
    let nodePositions: [Double]
    let nextIndex: Int?
    let alignedToColumns: Bool
    let marker: Image
    let tint: Color

    nonisolated var animatableData: Double {
        get { position }
        set { position = newValue }
    }

    var body: some View {
        let isLeftToRight = layoutDirection == .leftToRight
        let finished = nextIndex == nil
        let image = finished ? icon("checkmark.circle.fill", 18) : marker

        Canvas { context, size in
            let count = nodePositions.count
            let layout = MilestoneTrackLayout(width: size.width, nodePositions: nodePositions, alignedToColumns: alignedToColumns)
            let scale = layout.scale
            guard scale > 0 else { return }

            func point(_ x: CGFloat) -> CGPoint {
                CGPoint(x: isLeftToRight ? x : size.width - x, y: size.height / 2)
            }

            func bounds(at point: CGPoint, radius: CGFloat) -> CGRect {
                CGRect(origin: point, size: .zero).insetBy(dx: -radius * scale, dy: -radius * scale)
            }

            let start = point(layout.nodeX(0))
            let end = point(layout.nodeX(count - 1))
            let center = finished ? end : point(layout.markerX(at: position))
            let split = nextIndex == 0 ? start : center
            var remaining = Path()
            remaining.move(to: end)
            remaining.addLine(to: split)
            context.stroke(remaining, with: .color(.secondary.opacity(0.6)),
                           style: StrokeStyle(lineWidth: 2 * scale, lineCap: .round, dash: [2, 6]))
            var completed = Path()
            completed.move(to: start)
            completed.addLine(to: split)
            context.stroke(completed, with: .color(tint), lineWidth: 3 * scale)

            var cutout = context
            cutout.blendMode = .destinationOut
            var gap = markerSize / 2 + 3
            let reachedCount = nextIndex ?? count
            for index in 0..<count {
                if finished && index == count - 1 { continue }
                let node = point(layout.nodeX(index))
                let distance = abs(node.x - center.x) / scale
                gap = min(gap, max(markerSize / 2, distance - 7))

                // Only interior nodes can pass under the marker.
                let isEndpoint = index == 0 || index == count - 1
                let opacity = isEndpoint ? 1 : min(1, max(0, (distance - 19) / 4))
                let ring = Path(ellipseIn: bounds(at: node, radius: 4))
                if count > 2 && index < reachedCount {
                    context.fill(Path(ellipseIn: bounds(at: node, radius: 5)), with: .color(tint.opacity(opacity)))
                } else {
                    cutout.fill(ring, with: .color(.black.opacity(opacity)))
                    let color: Color = count == 2 ? .primary : (index == nextIndex ? tint : .secondary)
                    context.stroke(ring, with: .color(color.opacity(opacity)), lineWidth: 2.5 * scale)
                }
            }

            let footprint = Path(ellipseIn: bounds(at: center, radius: finished ? 9 : gap))
            cutout.fill(footprint, with: .color(.black))
            if let symbol = context.resolveSymbol(id: 0) {
                context.draw(symbol, in: bounds(at: center, radius: finished ? 9 : markerSize / 2))
            }
        } symbols: {
            image
                .resizable()
                .contentTransition(.opacity)
                .animation(AppMotion.quick, value: image)
                .scaledToFit()
                .frame(width: markerSize, height: markerSize)
                .foregroundStyle(tint)
                .tag(0)
        }
        // Position is interpolated by this view. Never stretch the symbol with that animation.
        .transaction { $0.animation = nil }
        .frame(height: markerSize)
    }
}

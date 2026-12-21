import AppDesignTokens
import SwiftUI

/// A series of nonnegative measurements with a movable selection and a value label.
/// Initialize selection to nil to leave the chart unselected until interaction.
public struct SelectableBarChart<Sample: Identifiable>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.colorScheme) private var colorScheme
    @ScaledMetric(relativeTo: .caption) private var labelHeight: CGFloat = 24
    @Binding private var selection: Sample.ID?
    @State private var entrance = SelectableBarChartEntrance()

    private let samples: [Sample]
    private let value: (Sample) -> Double
    private let label: (Sample) -> Text
    private let hasData: (Sample) -> Bool
    private let barAnimation: SelectableBarChartAnimation
    private let tint: Color
    private let unselectedTint: Color
    private let minimumBarHeight: CGFloat
    private let maximumValue: Double?
    private let accessibilityLabel: Text
    private let emptySelectionLabel: Text
    private let allowsScrubbing: Bool

    public init(
        samples: [Sample],
        selection: Binding<Sample.ID?>,
        tint: Color = .accentColor,
        maximumValue: Double? = nil,
        accessibilityLabel: Text = Text("Bar chart"),
        emptySelectionLabel: Text = Text("No selection"),
        allowsScrubbing: Bool = true,
        unselectedTint: Color? = nil,
        minimumBarHeight: CGFloat = 0,
        hasData: @escaping (Sample) -> Bool = { _ in true },
        barAnimation: SelectableBarChartAnimation = .none,
        value: @escaping (Sample) -> Double,
        label: @escaping (Sample) -> Text
    ) {
        if let maximumValue {
            precondition(maximumValue.isFinite && maximumValue > 0)
        }
        self.maximumValue = maximumValue
        self.accessibilityLabel = accessibilityLabel
        self.emptySelectionLabel = emptySelectionLabel
        self.allowsScrubbing = allowsScrubbing
        self.samples = samples
        _selection = selection
        self.tint = tint
        self.unselectedTint = unselectedTint ?? Color.primary.opacity(0.14)
        precondition(minimumBarHeight.isFinite && minimumBarHeight >= 0)
        self.minimumBarHeight = minimumBarHeight
        self.hasData = hasData
        self.barAnimation = barAnimation
        self.value = value
        self.label = label
    }

    var measurements: [Double?] {
        samples.map { sample in
            guard hasData(sample) else { return nil }
            let measurement = value(sample)
            return measurement.isFinite && measurement >= 0 ? measurement : nil
        }
    }

    func selectedIndex(in measurements: [Double?]) -> Int? {
        guard let index = samples.firstIndex(where: { $0.id == selection }),
              measurements[index] != nil else { return nil }
        return index
    }

    public var body: some View {
        let measurements = measurements
        let peak = maximumValue ?? measurements.compactMap { $0 }.max() ?? 0
        let selected = selectedIndex(in: measurements)
        let availableIDs: [Sample.ID] = samples.indices.compactMap {
            measurements[$0] == nil ? nil : samples[$0].id
        }
        let progress = barAnimation == .none || reduceMotion ? 1 : entrance.progress

        GeometryReader { proxy in
            let width = proxy.size.width
            let slot = width / CGFloat(max(1, samples.count))
            let height = max(0, proxy.size.height - labelHeight - 5)
            let heights = measurements.map { barHeight(value: $0 ?? 0, peak: peak, height: height) }

            HStack(alignment: .bottom, spacing: 0) {
                ForEach(samples.indices, id: \.self) { index in
                    UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4)
                        .fill(index == selected ? tint : unselectedTint)
                        .frame(height: heights[index])
                        .scaleEffect(x: 1, y: progress, anchor: .bottom)
                        .padding(.horizontal, min(2, slot * 0.1))
                        .frame(width: slot)
                }
            }
            .frame(width: width, height: proxy.size.height, alignment: .bottom)
            .overlay(alignment: .topLeading) {
                if let selected {
                    let center = (CGFloat(selected) + 0.5) * slot
                    let selectedBarHeight = heights[selected] * progress
                    label(samples[selected])
                        .font(.caption.bold())
                        .foregroundStyle(colorScheme == .dark ? Color.black : .white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .padding(.horizontal, 9)
                        .frame(height: labelHeight)
                        .background(Color.primary, in: Capsule())
                        .alignmentGuide(.leading) { dimensions in
                            -min(max(0, center - dimensions.width / 2), max(0, width - dimensions.width))
                        }
                        .offset(y: height - selectedBarHeight)
                }
            }
            .animation(reduceMotion ? nil : AppMotion.quick, value: selected)
            .animation(
                reduceMotion || barAnimation == .none || !entrance.hasPlayed ? nil : AppMotion.standard,
                value: heights
            )
            .contentShape(Rectangle())
            .onTapGesture { point in
                select(at: point.x, width: width, measurements: measurements)
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 8).onChanged { gesture in
                    guard abs(gesture.translation.width) > abs(gesture.translation.height) else { return }
                    select(at: gesture.location.x, width: width, measurements: measurements)
                },
                including: allowsScrubbing && isEnabled ? .all : .subviews
            )
        }
        .frame(minHeight: labelHeight + 44, idealHeight: 130)
        .modifier(SelectableBarChartEntranceModifier(
            entrance: $entrance, animation: barAnimation,
            hasPositiveValues: measurements.contains { ($0 ?? 0) > 0 }
        ))
        .onChange(of: availableIDs, initial: true) { _, ids in
            if let selection, !ids.contains(selection) { self.selection = nil }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(selected.map { label(samples[$0]) } ?? emptySelectionLabel)
        .accessibilityAdjustableAction { direction in
            guard isEnabled else { return }
            if let index = adjustedIndex(from: selected, direction: direction, measurements: measurements) {
                selection = samples[index].id
            }
        }
    }

    func barHeight(value: Double, peak: Double, height: CGFloat) -> CGFloat {
        guard value > 0, peak > 0, height > 0 else { return 0 }
        return min(height, max(minimumBarHeight, height * min(value / peak, 1)))
    }

    private func select(at x: CGFloat, width: CGFloat, measurements: [Double?]) {
        guard isEnabled, let index = sampleIndex(at: x, width: width, direction: layoutDirection) else { return }
        // Empty slots clear selection. A recorded zero remains a valid measurement.
        selection = measurements[index] == nil ? nil : samples[index].id
    }

    func adjustedIndex(
        from selected: Int?, direction: AccessibilityAdjustmentDirection, measurements: [Double?]
    ) -> Int? {
        let available = measurements.indices.filter { measurements[$0] != nil }
        switch direction {
        case .increment:
            return available.first { $0 > (selected ?? -1) } ?? selected
        case .decrement:
            return available.last { $0 < (selected ?? measurements.count) } ?? selected
        @unknown default:
            return nil
        }
    }

    func sampleIndex(at x: CGFloat, width: CGFloat, direction: LayoutDirection) -> Int? {
        guard width > 0, width.isFinite, x.isFinite, !samples.isEmpty else { return nil }
        let distance = direction == .leftToRight ? x : width - x
        let position = min(max(distance / width, 0), 1)
        return min(Int(position * CGFloat(samples.count)), samples.count - 1)
    }
}

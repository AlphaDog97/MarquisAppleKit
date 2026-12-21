import AppDesignTokens
import SwiftUI

/// A series of nonnegative measurements with a movable selection and a value label.
public struct SelectableBarChart<Sample: Identifiable>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.colorScheme) private var colorScheme
    @ScaledMetric(relativeTo: .caption) private var labelHeight: CGFloat = 24
    @Binding private var selection: Sample.ID?

    private let samples: [Sample]
    private let value: (Sample) -> Double
    private let label: (Sample) -> Text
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
        self.value = value
        self.label = label
    }

    public var body: some View {
        let values = samples.map { sample in
            let measurement = value(sample)
            return measurement.isFinite ? max(0, measurement) : 0
        }
        let peak = maximumValue ?? values.max() ?? 0
        let selected = samples.firstIndex { $0.id == selection }

        GeometryReader { proxy in
            let width = proxy.size.width
            let slot = width / CGFloat(max(1, samples.count))
            let height = max(0, proxy.size.height - labelHeight - 5)

            HStack(alignment: .bottom, spacing: 0) {
                ForEach(samples.indices, id: \.self) { index in
                    let barHeight = self.barHeight(value: values[index], peak: peak, height: height)
                    UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4)
                        .fill(index == selected ? tint : unselectedTint)
                        .frame(height: barHeight)
                        .padding(.horizontal, min(2, slot * 0.1))
                        .frame(width: slot)
                }
            }
            .frame(width: width, height: proxy.size.height, alignment: .bottom)
            .overlay(alignment: .topLeading) {
                if let selected {
                    let center = (CGFloat(selected) + 0.5) * slot
                    let selectedBarHeight = barHeight(value: values[selected], peak: peak, height: height)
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
            .contentShape(Rectangle())
            .onTapGesture { point in
                select(at: point.x, width: width)
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 8).onChanged { gesture in
                    guard abs(gesture.translation.width) > abs(gesture.translation.height) else { return }
                    select(at: gesture.location.x, width: width)
                },
                including: allowsScrubbing && isEnabled ? .all : .subviews
            )
        }
        .frame(minHeight: labelHeight + 44, idealHeight: 130)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(selected.map { label(samples[$0]) } ?? emptySelectionLabel)
        .accessibilityAdjustableAction { direction in
            guard isEnabled, !samples.isEmpty else { return }
            switch direction {
            case .increment:
                selection = samples[min((selected ?? -1) + 1, samples.count - 1)].id
            case .decrement:
                selection = samples[max((selected ?? samples.count) - 1, 0)].id
            @unknown default:
                break
            }
        }
    }

    func barHeight(value: Double, peak: Double, height: CGFloat) -> CGFloat {
        guard value > 0, peak > 0, height > 0 else { return 0 }
        return min(height, max(minimumBarHeight, height * min(value / peak, 1)))
    }

    private func select(at x: CGFloat, width: CGFloat) {
        guard isEnabled, let index = sampleIndex(at: x, width: width, direction: layoutDirection) else { return }
        selection = samples[index].id
    }

    func sampleIndex(at x: CGFloat, width: CGFloat, direction: LayoutDirection) -> Int? {
        guard width > 0, width.isFinite, x.isFinite, !samples.isEmpty else { return nil }
        let distance = direction == .leftToRight ? x : width - x
        let position = min(max(distance / width, 0), 1)
        return min(Int(position * CGFloat(samples.count)), samples.count - 1)
    }
}

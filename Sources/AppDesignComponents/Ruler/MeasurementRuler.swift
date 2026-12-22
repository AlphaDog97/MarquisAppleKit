import AppCore
import SwiftUI

/// A horizontal scale with a fixed center marker. Callers own units, precision and formatting.
/// A nil selection rests at the supplied anchor without writing it into the binding.
public struct MeasurementRuler: View {
    @Binding private var selection: Int?
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.layoutDirection) private var direction
    @GestureState private var dragging = false
    @State private var dragOrigin: DragOrigin?

    private let bounds: ClosedRange<Int>
    private let anchor: Int
    private let majorInterval: Int
    private let tint: Color
    private let feedbackEnabled: Bool
    private let label: Text
    private let value: Text
    private let tickLabel: (Int) -> Text

    public init(
        selection: Binding<Int?>,
        in bounds: ClosedRange<Int>,
        anchor: Int,
        majorInterval: Int = 10,
        tint: Color = .accentColor,
        feedbackEnabled: Bool = true,
        accessibilityLabel: Text,
        accessibilityValue: Text,
        tickLabel: @escaping (Int) -> Text
    ) {
        precondition(majorInterval > 0)
        _selection = selection
        self.bounds = bounds
        self.anchor = anchor
        self.majorInterval = majorInterval
        self.tint = tint
        self.feedbackEnabled = feedbackEnabled
        label = accessibilityLabel
        value = accessibilityValue
        self.tickLabel = tickLabel
    }

    private var scale: RulerScale {
        RulerScale(bounds: bounds, spacing: 8, reversed: direction == .rightToLeft)
    }

    private var centerTick: Int { scale.clamped(selection ?? anchor) }

    public var body: some View {
        GeometryReader { proxy in
            markings
                .contentShape(Rectangle())
                .simultaneousGesture(drag.exclusively(before: SpatialTapGesture().onEnded { tap in
                    select(scale.tick(from: centerTick, distance: tap.location.x - proxy.size.width / 2))
                }))
        }
        .frame(height: 60)
        .onChange(of: dragging) { _, active in
            if !active { dragOrigin = nil }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(value)
        .accessibilityAdjustableAction { adjustment in
            switch adjustment {
            case .increment: select(scale.shifted(centerTick, by: 1))
            case .decrement: select(scale.shifted(centerTick, by: -1))
            @unknown default: break
            }
        }
    }

    private enum DragOrigin {
        case horizontal(Int)
        case vertical
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 10, coordinateSpace: .global)
            .updating($dragging) { _, active, _ in active = true }
            .onChanged { gesture in
                let move = gesture.translation
                if dragOrigin == nil {
                    dragOrigin = abs(move.width) > abs(move.height) ? .horizontal(centerTick) : .vertical
                }
                guard case let .horizontal(start)? = dragOrigin else { return }
                select(scale.tick(from: start, distance: -move.width))
            }
            .onEnded { _ in dragOrigin = nil }
    }

    private func select(_ tick: Int) {
        guard isEnabled, tick != selection else { return }
        selection = tick
        if feedbackEnabled { HapticFeedback.selection() }
    }

    private var markings: some View {
        let scale = self.scale
        let tickAtCenter = centerTick
        return Canvas { context, size in
            let layout = RulerTickLayout(
                length: size.width, spacing: scale.spacing, currentTick: Double(tickAtCenter)
            )
            for offset in 0..<layout.count {
                let tick = layout.firstTick + Double(offset)
                guard let index = Int(exactly: tick), bounds.contains(index) else { continue }
                let x = layout.position(of: tick, reversed: scale.reversed)
                let major = index.isMultiple(of: majorInterval)
                let medium = majorInterval.isMultiple(of: 2) && index.isMultiple(of: majorInterval / 2)
                let height: CGFloat = major ? 26 : (medium ? 18 : 12)
                let mark = CGRect(x: x - 0.5, y: 33 - height, width: 1, height: height)
                context.fill(Path(mark), with: .color(Color.secondary.opacity(major ? 0.85 : 0.45)))
                if major {
                    let text = tickLabel(index).font(.system(size: 12).monospacedDigit())
                    context.draw(text, at: CGPoint(x: x, y: 47))
                }
            }
        }
        .foregroundStyle(.secondary)
        .mask {
            LinearGradient(
                colors: [.clear, .white, .white, .white, .white, .clear],
                startPoint: .leading, endPoint: .trailing
            )
        }
        .overlay(alignment: .top) {
            Capsule()
                .fill(selection == nil ? Color.secondary : tint)
                .frame(width: 3, height: 34)
        }
    }
}

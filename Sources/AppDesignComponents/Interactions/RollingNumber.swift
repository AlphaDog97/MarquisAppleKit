import AppDesignTokens
import SwiftUI

/// A formatted numeric readout whose changing digits roll in the direction of the value change.
public struct RollingNumber<Value: Comparable>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var countsDown = false
    @State private var displayedValue: Value

    private let value: Value
    private let format: (Value) -> Text
    private let animation: Animation?

    public init(
        _ value: Value,
        animation: Animation? = AppMotion.standard,
        format: @escaping (Value) -> Text
    ) {
        self.value = value
        self.animation = animation
        self.format = format
        _displayedValue = State(initialValue: value)
    }

    public var body: some View {
        format(displayedValue)
            .monospacedDigit()
            .contentTransition(reduceMotion || animation == nil ? .identity : .numericText(countsDown: countsDown))
            .animation(reduceMotion ? nil : animation, value: displayedValue)
            .onChange(of: value) { oldValue, newValue in
                countsDown = newValue < oldValue
                displayedValue = newValue
            }
    }
}

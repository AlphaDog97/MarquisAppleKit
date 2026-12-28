import SwiftUI

/// Two persistent content views that exchange positions around a trailing control.
public struct SwapStack<First: View, Second: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding private var isSwapped: Bool

    private let spacing: CGFloat
    private let secondaryOpacity: Double
    private let swapLabel: Text
    private let first: First
    private let second: Second

    public init(
        isSwapped: Binding<Bool>,
        swapLabel: Text,
        spacing: CGFloat = 20,
        secondaryOpacity: Double = 0.55,
        @ViewBuilder first: () -> First,
        @ViewBuilder second: () -> Second
    ) {
        _isSwapped = isSwapped
        self.swapLabel = swapLabel
        precondition((0...1).contains(secondaryOpacity))
        self.spacing = spacing
        self.secondaryOpacity = secondaryOpacity
        self.first = first()
        self.second = second()
    }

    public var body: some View {
        HStack(spacing: 4) {
            VStack(alignment: .leading, spacing: spacing) {
                // Identity follows the content so local state survives a swap.
                ForEach([isSwapped, !isSwapped], id: \.self) { showsSecond in
                    Group {
                        if showsSecond {
                            second
                        } else {
                            first
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .opacity(showsSecond ? secondaryOpacity : 1)
                    .zIndex(showsSecond ? 0 : 1)
                }
            }

            Button {
                isSwapped.toggle()
            } label: {
                AppIcon(systemName: "arrow.left.arrow.right", size: 18)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .rotationEffect(.degrees(isSwapped ? 180 : 0))
                    .frame(width: 32, height: 32)
                    .background(.tint, in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(swapLabel)
        }
        .animation(reduceMotion ? nil : .spring(duration: 0.46, bounce: 0.18), value: isSwapped)
    }
}

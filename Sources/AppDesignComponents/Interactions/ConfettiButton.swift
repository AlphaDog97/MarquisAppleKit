import SwiftUI

/// A capsule that celebrates a confirmed change from inactive to active.
/// The caller owns the operation and may confirm it asynchronously.
public struct ConfettiButton: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let title: Text
    private let completedTitle: Text
    private let isCompleted: Bool
    private let completedTint: Color
    private let celebrates: Bool
    private let action: () -> Void

    public init(
        _ title: Text,
        completedTitle: Text,
        isCompleted: Bool,
        completedTint: Color = .black,
        celebrates: Bool = true,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.completedTitle = completedTitle
        self.isCompleted = isCompleted
        self.completedTint = completedTint
        self.celebrates = celebrates
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            ZStack {
                title.opacity(isCompleted ? 0 : 1)
                completedTitle.opacity(isCompleted ? 1 : 0)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .frame(minWidth: 44, minHeight: 44)
            .background {
                Capsule().fill(.tint)
                    .overlay { Capsule().fill(completedTint).opacity(isCompleted ? 1 : 0) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(ConfirmationPressStyle(reduceMotion: reduceMotion))
        .accessibilityLabel(isCompleted ? completedTitle : title)
        .disabled(isCompleted)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: isCompleted)
        .overlay {
            if celebrates && !reduceMotion {
                ConfettiBurst(isCompleted: isCompleted)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }
}

private struct ConfirmationPressStyle: ButtonStyle {
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.92 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(reduceMotion ? nil : .spring(duration: 0.25), value: configuration.isPressed)
    }
}

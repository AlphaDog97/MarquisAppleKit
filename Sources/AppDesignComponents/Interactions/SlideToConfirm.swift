import AppCore
import AppDesignTokens
import SwiftUI

public struct SlideToConfirm: View {
    public enum State: Equatable, Sendable {
        case ready
        case submitting
        case succeeded
        case failed
    }

    @Environment(\.appTheme) private var theme
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @GestureState private var dragDistance: CGFloat?
    @Binding private var state: State

    private let title: Text
    private let submittingTitle: Text
    private let successTitle: Text
    private let retryTitle: Text
    private let onSubmit: () -> Void
    private let thumbSize: CGFloat = 44
    private let inset = AppSpacing.extraSmall
    private let threshold: CGFloat
    private let tint: Color?
    private let hapticsEnabled: Bool

    /// The control sets `state` to `.submitting` before invoking `onSubmit`.
    /// Set the binding to `.succeeded` or `.failed` when the operation resolves.
    public init(
        _ title: Text,
        submittingTitle: Text,
        successTitle: Text,
        retryTitle: Text,
        state: Binding<State>,
        threshold: CGFloat = 0.85,
        tint: Color? = nil,
        hapticsEnabled: Bool = true,
        onSubmit: @escaping () -> Void
    ) {
        precondition(threshold > 0 && threshold <= 1)
        self.threshold = threshold
        self.tint = tint
        self.hapticsEnabled = hapticsEnabled
        self.title = title
        self.submittingTitle = submittingTitle
        self.successTitle = successTitle
        self.retryTitle = retryTitle
        _state = state
        self.onSubmit = onSubmit
    }

    public var body: some View {
        statusTitle
            .appTextStyle(.control)
            .multilineTextAlignment(.center)
            .foregroundStyle(theme.textPrimary)
            .padding(.horizontal, thumbSize + inset + AppSpacing.extraSmall)
            .padding(.vertical, AppSpacing.small)
            .frame(maxWidth: .infinity, minHeight: thumbSize + inset * 2)
            .allowsHitTesting(false)
            .background {
                GeometryReader { geometry in
                    let travel = max(0, geometry.size.width - thumbSize - inset * 2)
                    let offset = min(max(dragDistance ?? 0, 0), travel)
                    let position = acceptsSubmission ? offset : travel
                    let fillWidth = state == .submitting || state == .succeeded
                        ? geometry.size.width
                        : (offset > 0 ? offset + thumbSize / 2 + inset : 0)

                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(theme.surface)
                            .overlay {
                                Capsule().strokeBorder(theme.border)
                            }

                        Rectangle()
                            .fill(accent.opacity(0.16))
                            .frame(width: fillWidth)
                            .allowsHitTesting(false)

                        thumb
                            .padding(.leading, inset)
                            .offset(x: direction * position)
                            .gesture(dragGesture(travel: travel), including: canSubmit && travel > 0 ? .all : .none)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                }
            }
            .clipShape(Capsule())
            .opacity(isEnabled ? 1 : 0.55)
            .animation(reduceMotion ? nil : AppMotion.quick, value: state)
            .animation(reduceMotion ? nil : AppMotion.quick, value: dragDistance == nil)
            .focusable(canSubmit, interactions: .activate)
            .onKeyPress(keys: [.space, .return], phases: .down) { _ in
                submit()
                return .handled
            }
            .accessibilityRepresentation {
                Button(action: submit) {
                    statusTitle
                }
                .disabled(!canSubmit)
            }
    }

    private var acceptsSubmission: Bool {
        state == .ready || state == .failed
    }

    private var canSubmit: Bool {
        isEnabled && acceptsSubmission
    }

    private var direction: CGFloat {
        layoutDirection == .leftToRight ? 1 : -1
    }

    private var statusTitle: Text {
        switch state {
        case .ready: title
        case .submitting: submittingTitle
        case .succeeded: successTitle
        case .failed: retryTitle
        }
    }

    private var accent: Color {
        state == .succeeded ? theme.success : (tint ?? theme.primary)
    }

    private var thumb: some View {
        ZStack {
            Circle().fill(accent)
            if state == .submitting {
                ProgressView().tint(theme.onPrimary)
            } else {
                AppIcon(systemName: state == .succeeded ? "checkmark" : "chevron.forward", size: 24)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(theme.onPrimary)
            }
        }
        .frame(width: thumbSize, height: thumbSize)
    }

    private func dragGesture(travel: CGFloat) -> some Gesture {
        DragGesture(coordinateSpace: .global)
            .updating($dragDistance) { value, distance, _ in
                if abs(value.translation.width) > abs(value.translation.height) {
                    distance = direction * value.translation.width
                }
            }
            .onEnded { value in
                if abs(value.translation.width) > abs(value.translation.height),
                   direction * value.translation.width >= travel * threshold {
                    submit()
                }
            }
    }

    private func submit() {
        guard canSubmit else { return }
        state = .submitting
        if hapticsEnabled {
            HapticFeedback.impact(.light)
        }
        onSubmit()
    }
}

import SwiftUI

/// A chart can opt into native bar growth without changing existing callers.
public enum SelectableBarChartAnimation: Sendable, Equatable {
    case none
    case onAppear
    /// Starts at first scroll visibility on supported OS versions.
    case whenVisible
}

struct SelectableBarChartEntrance {
    private(set) var hasPlayed = false
    private(set) var progress: CGFloat = 0

    mutating func complete() {
        hasPlayed = true
        progress = 1
    }
}

struct SelectableBarChartEntranceModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var entrance: SelectableBarChartEntrance
    let animation: SelectableBarChartAnimation
    let hasPositiveValues: Bool

    @State private var isVisible = false

    func body(content: Content) -> some View {
        visibility(content)
            .task(id: isVisible && hasPositiveValues && animation != .none) {
                guard isVisible, hasPositiveValues, animation != .none, !entrance.hasPlayed else { return }
                if reduceMotion {
                    completeImmediately()
                    return
                }

                // Separate the zero-height frame from the animated presentation.
                do {
                    try await Task.sleep(for: .milliseconds(40))
                } catch {
                    return
                }
                guard !Task.isCancelled, isVisible, !entrance.hasPlayed else { return }
                withAnimation(.easeOut(duration: 0.65)) {
                    entrance.complete()
                }
            }
            .onChange(of: reduceMotion) { _, enabled in
                if enabled { completeImmediately() }
            }
    }

    @ViewBuilder
    private func visibility(_ content: Content) -> some View {
        if animation == .none {
            content
        } else if #available(iOS 18.0, macOS 15.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *),
                  animation == .whenVisible {
            content
                .onScrollVisibilityChange(threshold: 0.1) { isVisible = $0 }
                .onDisappear { isVisible = false }
        } else {
            content
                .onAppear { isVisible = true }
                .onDisappear { isVisible = false }
        }
    }

    private func completeImmediately() {
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) { entrance.complete() }
    }
}

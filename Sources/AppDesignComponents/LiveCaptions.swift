import AppDesignTokens
import SwiftUI

/// A compact transcript. Supply the last completed turn and replace the partial turn as it changes.
public struct LiveCaptions: View {
    public struct Turn: Equatable, Sendable {
        public let speaker: String
        public let text: String

        public init(speaker: String, text: String) {
            self.speaker = speaker
            self.text = text
        }
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let previous: Turn?
    private let partial: Turn?
    private let tint: Color
    private let showsSpeaker: Bool
    private let showsCursor: Bool
    private let spacing: CGFloat

    public init(
        previous: Turn?,
        partial: Turn?,
        tint: Color = .accentColor,
        showsSpeaker: Bool = true,
        showsCursor: Bool = true,
        spacing: CGFloat = AppSpacing.large
    ) {
        self.showsSpeaker = showsSpeaker
        self.showsCursor = showsCursor
        self.spacing = spacing
        self.previous = previous
        self.partial = partial
        self.tint = tint
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: spacing) {
            if let previous {
                VStack(alignment: .leading, spacing: AppSpacing.extraSmall) {
                    if showsSpeaker { speaker(previous.speaker) }
                    Text(previous.text).font(.headline)
                }
                .foregroundStyle(.secondary)
                .accessibilityElement(children: .combine)
            }

            if let partial {
                VStack(alignment: .leading, spacing: AppSpacing.extraSmall) {
                    if showsSpeaker {
                        speaker(partial.speaker)
                            .foregroundStyle(tint)
                    }
                    let cursor = Text(verbatim: showsCursor ? "▏" : "").foregroundColor(tint)
                    Text("\(partial.text)\(cursor)")
                        .font(.title3.weight(.semibold))
                        .accessibilityLabel(Text(partial.text))
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .animation(reduceMotion ? nil : AppMotion.standard, value: previous)
    }

    private func speaker(_ name: String) -> some View {
        Text(name)
            .font(.caption.bold())
            .textCase(.uppercase)
            .tracking(1.2)
    }
}

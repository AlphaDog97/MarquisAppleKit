import AppDesignComponents
import SwiftUI

struct InteractionDemo: View {
    enum Example { case swap, confetti }

    let example: Example
    let isThumbnail: Bool
    let isVisible: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var active = false

    private var autoplay: Bool {
        isThumbnail && isVisible && !reduceMotion && scenePhase == .active
    }

    var body: some View {
        VStack(spacing: 20) {
            Group {
                switch example {
                case .swap:
                    SwapStack(isSwapped: $active, swapLabel: Text("Swap languages")) {
                        phrase("EN", "Where is the station?")
                    } second: {
                        phrase("ES", "¿Dónde está la estación?")
                    }
                case .confetti:
                    reminder
                }
            }
            .padding(20)
            .background(Color(white: 0.08), in: .rect(cornerRadius: 26))
            .foregroundStyle(.white)
            .tint(.orange)

            if !isThumbnail && example == .confetti {
                Button("Reset", systemImage: "arrow.counterclockwise") {
                    active = false
                }
                .disabled(!active)
            }
        }
        .task(id: autoplay) {
            guard autoplay else { return }
            do {
                while !Task.isCancelled {
                    try await Task.sleep(for: .seconds(active ? 2.2 : 1.5))
                    try Task.checkCancellation()
                    active.toggle()
                }
            } catch {
                // Stop when the preview leaves the catalog or the app goes inactive.
            }
        }
    }

    private func phrase(_ language: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(language)
                .font(.caption2.bold())
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(.white.opacity(0.2), in: Capsule())
            Text(text)
                .font(.title3.bold())
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var reminder: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("“Remind me to buy oat milk at 6”")
                .font(.headline)
                .foregroundStyle(.white.opacity(0.65))

            VStack(alignment: .leading, spacing: 2) {
                Text("Buy oat milk").font(.headline)
                Text("Today at 6:00 PM").font(.subheadline).foregroundStyle(.secondary)
                ConfettiButton(Text("Add"), completedTitle: Text("Added"), isCompleted: active) {
                    active = true
                }
            }
            .foregroundStyle(.black)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white, in: .rect(cornerRadius: 20))
        }
    }
}

import SwiftUI

#if DEBUG
#Preview("Swap and confirm") {
    MotionExample()
}

private struct MotionExample: View {
    @State private var swapped = false
    @State private var added = false

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwapStack(isSwapped: $swapped, swapLabel: Text("交换语言")) {
                phrase("EN", "Where is the station?")
            } second: {
                phrase("ES", "¿Dónde está la estación?")
            }

            Divider()

            VStack(alignment: .leading, spacing: 4) {
                Text("买燕麦奶").font(.headline)
                Text("今天 18:00").foregroundStyle(.secondary)
                ConfettiButton(Text("添加"), completedTitle: Text("已添加"), isCompleted: added) {
                    added = true
                }
            }
            Button("重置") { added = false }
        }
        .padding(24)
        .frame(width: 280)
        .tint(.orange)
    }

    private func phrase(_ language: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(language).font(.caption.bold())
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.quaternary, in: Capsule())
            Text(text).font(.title2.bold())
        }
    }
}
#endif

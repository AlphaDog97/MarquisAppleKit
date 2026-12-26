import AppDesignComponents
import SwiftUI

struct ArcMenuDemo: View {
    let isThumbnail: Bool
    @State private var count = 3
    @State private var style: ArcMenuStyle = .adaptive
    @State private var selected: Activity?

    private let activities = [
        Activity(id: "Strength", symbol: "figure.strengthtraining.traditional"),
        Activity(id: "Functional", symbol: "figure.strengthtraining.functional"),
        Activity(id: "Boxing", symbol: "figure.boxing"),
        Activity(id: "Cycling", symbol: "figure.indoor.cycle"),
        Activity(id: "Running", symbol: "figure.run")
    ]

    var body: some View {
        VStack(spacing: 20) {
            if !isThumbnail {
                Picker("Options", selection: $count) {
                    ForEach(1...activities.count, id: \.self) { Text("\($0)") }
                }
                .pickerStyle(.segmented)
                Picker("Layout", selection: $style) {
                    Text("List").tag(ArcMenuStyle.list)
                    Text("Fan").tag(ArcMenuStyle.fan)
                    Text("Inline").tag(ArcMenuStyle.inline)
                    Text("Adaptive").tag(ArcMenuStyle.adaptive)
                }
                .pickerStyle(.segmented)
                Spacer()
            }

            ArcMenu(Array(activities.prefix(count)), style: style, onSelect: { selected = $0 }) { open in
                Button(action: open) {
                    Label(selected?.id ?? "Start", systemImage: selected?.symbol ?? "play.fill")
                        .font(.headline)
                        .frame(minWidth: count == 3 ? 218 : 138, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .tint(.green)
                .onAppear { if isThumbnail { open() } }
            } row: { activity in
                Label(activity.id, systemImage: activity.symbol)
                    .foregroundStyle(.primary, .green)
            }
            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: .systemGroupedBackground))
        .arcMenuContainer()
        .allowsHitTesting(!isThumbnail)
    }

    private struct Activity: Identifiable {
        let id: String
        let symbol: String
    }
}

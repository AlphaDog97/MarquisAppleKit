import AppDesignTokens
import SwiftUI

/// A checklist with one progress segment per visible item. The caller owns completion state.
public struct ProgressChecklist<Item: Identifiable, Row: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding private var completed: Set<Item.ID>

    private let items: [Item]
    private let tint: Color
    private let showsProgress: Bool
    private let allowsEditing: Bool
    private let strikesThroughCompleted: Bool
    private let progressLabel: (Int, Int) -> Text
    private let row: (Item) -> Row

    public init(
        _ items: [Item],
        completed: Binding<Set<Item.ID>>,
        tint: Color = .accentColor,
        showsProgress: Bool = true,
        allowsEditing: Bool = true,
        strikesThroughCompleted: Bool = true,
        progressLabel: @escaping (Int, Int) -> Text = { Text("\($0) of \($1) completed") },
        @ViewBuilder row: @escaping (Item) -> Row
    ) {
        self.items = items
        _completed = completed
        self.tint = tint
        self.row = row
        self.showsProgress = showsProgress
        self.allowsEditing = allowsEditing
        self.strikesThroughCompleted = strikesThroughCompleted
        self.progressLabel = progressLabel
    }

    var completedCount: Int {
        items.lazy.filter { completed.contains($0.id) }.count
    }

    public var body: some View {
        let count = completedCount
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            if showsProgress {
                summary(count)
            }

            VStack(spacing: 0) {
                ForEach(items) { item in
                    let isDone = completed.contains(item.id)
                    Group {
                        if allowsEditing {
                            Button {
                                if isDone {
                                    completed.remove(item.id)
                                } else {
                                    completed.insert(item.id)
                                }
                            } label: {
                                itemLabel(item, isDone: isDone)
                            }
                            .buttonStyle(.plain)
                        } else {
                            itemLabel(item, isDone: isDone)
                                .accessibilityElement(children: .combine)
                        }
                    }
                    .accessibilityAddTraits(isDone ? .isSelected : [])
                    .animation(reduceMotion ? nil : AppMotion.quick, value: isDone)
                }
            }
        }
    }

    private func summary(_ count: Int) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            HStack(alignment: .firstTextBaseline, spacing: AppSpacing.extraSmall) {
                RollingNumber(count) { Text($0, format: .number) }
                    .font(.largeTitle.bold())
                Text("/ \(items.count)")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(progressLabel(count, items.count))

            if !items.isEmpty {
                SegmentedProgressBar(progress: Double(count) / Double(items.count), segments: items.count, tint: tint)
                    .frame(height: 6)
                    .accessibilityHidden(true)
            }
        }
    }

    private func itemLabel(_ item: Item, isDone: Bool) -> some View {
        HStack(spacing: AppSpacing.small) {
            AppIcon(systemName: isDone ? "checkmark.circle.fill" : "circle", size: 20)
                .foregroundStyle(isDone ? tint : Color.secondary)
                .accessibilityHidden(true)
            row(item)
                .strikethrough(isDone && strikesThroughCompleted)
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
    }
}

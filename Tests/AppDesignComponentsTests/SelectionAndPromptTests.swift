import SwiftUI
import Testing
@testable import AppDesignComponents

@MainActor
struct SelectionAndPromptTests {
    private struct Option: Identifiable {
        let id: Int
    }

    @Test
    func arcIconTicksFollowTheFirstAndLastIcons() {
        func insets(_ count: Int, at center: CGFloat) -> EdgeInsets {
            let picker = ArcIconPicker(
                items: (0..<count).map(Option.init),
                selection: .constant(0),
                accessibilityLabel: Text("Options"),
                optionLabel: { Text(String($0.id)) },
                icon: { _ in EmptyView() }
            )
            return picker.tickInsets(around: center)
        }

        #expect(insets(3, at: 0) == EdgeInsets(top: 52, leading: 0, bottom: 4, trailing: 0))
        #expect(insets(3, at: 1) == EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
        #expect(insets(3, at: 2) == EdgeInsets(top: 4, leading: 0, bottom: 52, trailing: 0))
        #expect(insets(2, at: 0.5) == EdgeInsets(top: 28, leading: 0, bottom: 28, trailing: 0))
        #expect(insets(1, at: 0) == EdgeInsets(top: 52, leading: 0, bottom: 52, trailing: 0))
    }

    @Test
    func immediateAndConfirmedPickersAcceptDifferentBindings() {
        let items = [Option(id: 1)]
        let immediate = PreviewPicker(
            items: items, immediateSelection: .constant(1),
            accessibilityLabel: { Text(String($0.id)) },
            accessibilityIdentifier: { "item-\($0.id)" },
            preview: { Text(String($0.id)) },
            thumbnail: { Text(String($0.id)) }
        )
        let draft = PreviewPicker(
            items: items, selection: .constant(nil), confirmTitle: Text("Apply"),
            accessibilityLabel: { Text(String($0.id)) },
            preview: { Text(String($0.id)) },
            thumbnail: { Text(String($0.id)) },
            onConfirm: { _ in Issue.record("Rendering and tapping must not confirm a draft") }
        )
        _ = immediate.body
        _ = draft.body
        draft.choose(items[0])
    }

    @Test
    func actionPickerWaitsForATapThenDeliversTheTappedItem() {
        let options = [Option(id: 1), Option(id: 2)]
        var picks: [Int] = []
        let picker = PreviewPicker(
            items: options,
            accessibilityLabel: { Text(String($0.id)) },
            accessibilityIdentifier: { "item-\($0.id)" },
            thumbnail: { Text(String($0.id)) },
            onSelect: { picks.append($0.id) }
        )
        _ = picker.body
        #expect(picks.isEmpty)
        picker.choose(options[1])
        #expect(picks == [2])
    }

    @Test
    func promptFeedbackIsOptOut() {
        let action = ActionPromptAction("Cancel", role: .cancel, accessibilityIdentifier: "cancel")
        let standard = ActionPromptState(style: .info, title: "Test", actions: [action])
        let silent = ActionPromptState(style: .info, title: "Test", actions: [action], feedbackEnabled: false)
        #expect(standard.feedbackEnabled)
        #expect(!silent.feedbackEnabled)
        #expect(silent.actions.first?.accessibilityIdentifier == "cancel")
    }
}

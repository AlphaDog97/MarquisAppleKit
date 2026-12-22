import SwiftUI
import Testing
@testable import AppDesignComponents

@MainActor
struct AppSegmentedPickerTests {
    @MainActor
    private final class Selection {
        var value = "first"
        var writes: [String] = []

        var binding: Binding<String> {
            Binding(get: { self.value }, set: { value in
                self.writes.append(value)
                self.value = value
            })
        }
    }

    private func makePicker(_ model: Selection) -> AppSegmentedPicker<String> {
        AppSegmentedPicker("Options", selection: model.binding, options: [
            .init("first", "First", systemImage: "book", accessibilityIdentifier: "first"),
            .init("second", "Second", accessibilityIdentifier: "second")
        ], feedbackEnabled: false)
    }

    @Test
    func onlyChangesFromEnabledOptionsWriteToTheBinding() {
        let model = Selection()
        let picker = makePicker(model)
        picker.select("first", enabled: true)
        picker.select("second", enabled: false)
        picker.select("missing", enabled: true)
        #expect(model.writes.isEmpty)
        picker.select("second", enabled: true)
        picker.select("second", enabled: true)
        #expect(model.writes == ["second"])
        #expect(model.value == "second")
    }

    @Test
    func externalChangesDoNotResetTheSelectionOrReplayTheSetter() {
        let model = Selection()
        let picker = makePicker(model)
        model.value = "second"
        picker.select("second", enabled: true)
        #expect(model.writes.isEmpty)
        model.value = "not-in-list"
        _ = makePicker(model)
        #expect(model.value == "not-in-list")
        picker.select("first", enabled: true)
        #expect(model.writes == ["first"])
    }

    @Test
    func rowReservesTheSameWidthForEverySegment() {
        let layout = AppSegmentedPickerLayout(accessibilitySize: false)
        let row = layout.dimensions(width: 320, count: 3, widest: 96) { _ in 44 }
        #expect(!row.vertical)
        #expect(row.itemSize == CGSize(width: 104, height: 44))
        #expect(row.size == CGSize(width: 320, height: 44))
    }

    @Test
    func narrowAndAccessibilityLayoutsUseFullWidthAndAllowWrapping() {
        let normal = AppSegmentedPickerLayout(accessibilitySize: false)
        let exact = normal.dimensions(width: 244, count: 2, widest: 120) { _ in 44 }
        let narrow = normal.dimensions(width: 243, count: 2, widest: 120) { _ in 44 }
        #expect(!exact.vertical)
        #expect(narrow.vertical)
        #expect(narrow.itemSize.width == 243)
        #expect(narrow.size.height == 92)

        let large = AppSegmentedPickerLayout(accessibilitySize: true)
        let column = large.dimensions(width: 400, count: 2, widest: 120) { _ in 70 }
        #expect(column.vertical)
        #expect(column.size.height == 144)
    }

    @Test
    func unboundedAndEmptyProposalsStayFinite() {
        let layout = AppSegmentedPickerLayout(accessibilitySize: false)
        let row = layout.dimensions(width: .infinity, count: 2, widest: 80) { _ in 44 }
        #expect(row.size == CGSize(width: 164, height: 44))
        let empty = layout.dimensions(width: nil, count: 0, widest: 0) { _ in 44 }
        #expect(empty.size == .zero)
    }
}

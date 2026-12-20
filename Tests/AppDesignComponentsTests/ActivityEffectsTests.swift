import SwiftUI
import Testing
@testable import AppDesignComponents

@Test("Inbox swipes respect the card width, vertical scrolling and reading direction")
func cardSwipeActions() {
    let short = CGSize(width: 36, height: 0)
    let vertical = CGSize(width: 76, height: 100)
    let left = CGSize(width: -76, height: 10)
    #expect(CardSwipe.edge(for: short, width: 200, direction: .leftToRight) == nil)
    #expect(CardSwipe.edge(for: vertical, width: 200, direction: .leftToRight) == nil)
    #expect(CardSwipe.edge(for: left, width: 200, direction: .leftToRight) == .leading)
    #expect(CardSwipe.edge(for: left, width: 200, direction: .rightToLeft) == .trailing)
}

@MainActor
@Test("Elapsed progress saturates and preserves fractional seconds")
func elapsedTimeFraction() {
    let goal = Duration.seconds(2)
    #expect(ElapsedTimeProgress(elapsed: .seconds(-1), goal: goal, label: Text("")).progress == 0)
    #expect(ElapsedTimeProgress(elapsed: .milliseconds(500), goal: goal, label: Text("")).progress == 0.25)
    #expect(ElapsedTimeProgress(elapsed: .seconds(3), goal: goal, label: Text("")).progress == 1)
}

@MainActor
@Test("Only visible checklist IDs contribute to progress")
func visibleChecklistCount() {
    struct Item: Identifiable { let id: Int }
    let items = [Item(id: 1), Item(id: 2)]
    let checklist = ProgressChecklist(items, completed: .constant([1, 3, 4])) { Text("\($0.id)") }
    #expect(checklist.completedCount == 1)
}

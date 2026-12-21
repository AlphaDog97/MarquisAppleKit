import XCTest
@testable import AppDesignComponents

final class ArcWheelLayoutTests: XCTestCase {
    func testDragSnapsToNearestRow() {
        XCTAssertEqual(ArcWheelLayout.target(from: 3, translation: -28, predicted: -28, stride: 50, count: 8), 4)
        XCTAssertEqual(ArcWheelLayout.target(from: 3, translation: 22, predicted: 22, stride: 50, count: 8), 3)
    }

    func testMomentumIsLimitedAndCannotPassEndpoints() {
        XCTAssertEqual(ArcWheelLayout.target(from: 3, translation: 0, predicted: -900, stride: 50, count: 8), 5)
        XCTAssertEqual(ArcWheelLayout.target(from: 1, translation: 100, predicted: 600, stride: 50, count: 8), 0)
        XCTAssertEqual(ArcWheelLayout.target(from: 6, translation: -200, predicted: -600, stride: 50, count: 8), 7)
    }

    func testVisibleWindow() {
        XCTAssertTrue(ArcWheelLayout.visibleIndices(at: 0, count: 0).isEmpty)
        XCTAssertEqual(ArcWheelLayout.visibleIndices(at: 1, count: 1), 0..<1)
        XCTAssertEqual(ArcWheelLayout.visibleIndices(at: 50, count: 100), 47..<54)
        XCTAssertEqual(ArcWheelLayout.visibleIndices(at: 99, count: 100), 96..<100)
        XCTAssertEqual(ArcWheelLayout.inset(-2, stride: 52), ArcWheelLayout.inset(2, stride: 52))
    }
}

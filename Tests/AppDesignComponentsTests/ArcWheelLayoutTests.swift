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

    func testExpandedHeightFollowsRowCountAndTextScale() {
        for (count, height) in [(0, 0), (1, 52), (2, 130), (3, 182), (4, 234), (5, 286), (12, 286)] {
            XCTAssertEqual(ArcWheelLayout.expandedHeight(count: count, stride: 52), CGFloat(height))
        }
        XCTAssertEqual(ArcWheelLayout.expandedHeight(count: 2, stride: 80), 200)
    }

    func testEmptyAndSingleItemHaveNoScale() {
        let empty = ArcWheelLayout(position: 0, count: 0)
        XCTAssertTrue(empty.rowIndices.isEmpty)
        XCTAssertTrue(empty.tickIndices.isEmpty)
        let single = ArcWheelLayout(position: 0, count: 1)
        XCTAssertEqual(single.rowIndices, 0..<1)
        XCTAssertTrue(single.tickIndices.isEmpty)
    }

    func testEveryShortListFitsAtEverySelection() {
        for count in 2...5 {
            for index in 0..<count {
                let layout = ArcWheelLayout(position: CGFloat(index), count: count)
                XCTAssertEqual(layout.rowIndices, 0..<count)
                XCTAssertEqual(layout.tickIndices, 0..<((count - 1) * 3 + 1))
                XCTAssertEqual(layout.center, CGFloat(count - 1) / 2)
                XCTAssertEqual(layout.markerOffset, CGFloat(index) - layout.center)
                XCTAssertEqual(layout.arcDistance(to: CGFloat(index)), 0)
                for row in layout.rowIndices {
                    XCTAssertEqual(layout.visibility(at: CGFloat(row)), 1)
                    XCTAssertLessThanOrEqual(abs(layout.arcDistance(to: CGFloat(row))), 2)
                }
            }
        }
    }

    func testLongListKeepsFiveRowsAtBothEnds() {
        let start = ArcWheelLayout(position: 0, count: 100)
        let middle = ArcWheelLayout(position: 50, count: 100)
        let end = ArcWheelLayout(position: 99, count: 100)
        XCTAssertEqual(start.rowIndices, 0..<5)
        XCTAssertEqual(start.markerOffset, -2)
        XCTAssertEqual(middle.rowIndices, 48..<53)
        XCTAssertEqual(middle.markerOffset, 0)
        XCTAssertEqual(end.rowIndices, 95..<100)
        XCTAssertEqual(end.markerOffset, 2)
        XCTAssertEqual(end.tickIndices, 285..<298)
        XCTAssertEqual(ArcWheelLayout.inset(-2, stride: 52), ArcWheelLayout.inset(2, stride: 52))
    }

    func testFractionalPositionFadesBothEdgesInStepWithTicks() {
        let layout = ArcWheelLayout(position: 2.25, count: 6)
        XCTAssertEqual(layout.rowIndices, 0..<6)
        XCTAssertEqual(layout.visibility(at: 0), 0.75)
        XCTAssertEqual(layout.visibility(at: 1.0 / 3), 0.75)
        XCTAssertEqual(layout.visibility(at: 4 + 1.0 / 3), 0.25)
        XCTAssertEqual(layout.visibility(at: 5), 0.25)
        XCTAssertEqual(layout.tickIndices, 0..<16)
    }
}

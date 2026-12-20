import XCTest
import AppNumericMotion

final class NumericMotionTests: XCTestCase {
    func testRevealKeepsFormattingAndDigitPositions() {
        XCTAssertEqual(NumericMotion.initialDigits(for: "−12.5%"), "−00.0%")
        XCTAssertEqual(NumericMotion.initialDigits(for: "7 时 42 分"), "0 时 00 分")
        XCTAssertEqual(NumericMotion.initialDigits(for: "+1,806 kcal"), "+0,000 kcal")
        XCTAssertEqual(NumericMotion.initialDigits(for: "—"), "—")
    }

    func testRollRequiresVisibleDigitsAndMotionPermission() {
        XCTAssertTrue(NumericMotion.canRoll("0", enabled: true, reduceMotion: false, dimmed: false))
        XCTAssertFalse(NumericMotion.canRoll("—", enabled: true, reduceMotion: false, dimmed: false))
        XCTAssertFalse(NumericMotion.canRoll("就绪", enabled: true, reduceMotion: false, dimmed: false))
        XCTAssertFalse(NumericMotion.canRoll("12", enabled: false, reduceMotion: false, dimmed: false))
        XCTAssertFalse(NumericMotion.canRoll("12", enabled: true, reduceMotion: true, dimmed: false))
        XCTAssertFalse(NumericMotion.canRoll("12", enabled: true, reduceMotion: false, dimmed: true))
    }

    func testLiveReadoutsStayClearAndSettleBeforeSummaryValues() {
        for motion in [NumericMotion.live, .count, .energy] {
            XCTAssertEqual(motion.peakBlur, 0)
            XCTAssertLessThan(motion.duration, NumericMotion.load.duration)
        }
    }
}

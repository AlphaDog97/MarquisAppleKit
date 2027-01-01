import CoreGraphics
import XCTest
@testable import AppCompanion

final class CompanionMotionTests: XCTestCase {
    private func pose(
        _ expression: CompanionExpression,
        at time: Double? = nil,
        intensity: CompanionIntensity = .exaggerated
    ) -> CompanionPose {
        CompanionPose.sample(expression, time: time, intensity: intensity)
    }

    func testEachExpressionHasADistinctStillWithoutSpontaneousBlinking() {
        XCTAssertEqual(CompanionExpression.allCases.count, 36)
        for intensity in CompanionIntensity.allCases {
            var seen: [CompanionPose] = []
            for expression in CompanionExpression.allCases {
                let still = pose(expression, intensity: intensity)
                XCTAssertFalse(seen.contains(still), "\(expression) at \(intensity)")
                XCTAssertEqual(still.blinkLeft, 0)
                XCTAssertEqual(still.blinkRight, 0)
                seen.append(still)
            }
        }
    }

    func testTransparentExpressionsPreserveDrawingStateAndRemainDistinctAtWidgetSize() throws {
        let side = 72
        let context = try XCTUnwrap(CGContext(
            data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        let bytes = try XCTUnwrap(context.data)
        context.scaleBy(x: 2, y: 2)
        let transform = context.ctm
        let rect = CGRect(x: 0, y: 0, width: 36, height: 36)
        for dark in [false, true] {
            var images = Set<Data>()
            for expression in CompanionExpression.allCases {
                context.clear(rect)
                CompanionSticker(expression).draw(in: context, size: rect.size, dark: dark)
                XCTAssertEqual(transform, context.ctm)
                let image = Data(bytes: bytes, count: side * side * 4)
                XCTAssertEqual(image[3], 0)
                if expression == .calm {
                    // The space between the eyes and mouth must show the host background.
                    XCTAssertEqual(image[(side * side / 2 + side / 2) * 4 + 3], 0)
                }
                XCTAssertTrue(stride(from: 3, to: image.count, by: 4).contains { image[$0] > 0 })
                XCTAssertTrue(images.insert(image).inserted, "\(expression)")
            }
        }
    }

    func testCustomDrawingReceivesTheInterpolatedPoseAndRestoresTheContext() throws {
        struct Renderer: CompanionRenderer {
            func draw(in drawing: CompanionDrawing) {
                XCTAssertEqual(drawing.pose.lookX, 10.5)
                XCTAssertEqual(drawing.pose.lookY, -7)
                XCTAssertEqual(drawing.gain, 0)
                XCTAssertFalse(drawing.compact)
                XCTAssertTrue(drawing.dark)
                drawing.applyMotion()
                let transform = drawing.context.ctm
                var adjusted = drawing
                adjusted.eyeSpacing *= 0.9
                adjusted.mouthY += 5
                adjusted.drawFace(y: -8, scale: 0.42, cheek: 42)
                XCTAssertEqual(transform, drawing.context.ctm)
                XCTAssertEqual(adjusted.mouthY - drawing.mouthY, 5)
            }
        }

        let context = try XCTUnwrap(CGContext(
            data: nil, width: 120, height: 120, bitsPerComponent: 8, bytesPerRow: 480,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        let transform = context.ctm
        let frame = CompanionSticker(.calm, gaze: CGPoint(x: 2, y: -2), pressed: true)
            .transitioning(from: CompanionSticker(.calm), progress: 0.5)
        frame.draw(in: context, size: CGSize(width: 120, height: 120), dark: true, renderer: Renderer())
        XCTAssertEqual(context.ctm, transform)
        XCTAssertTrue(Data(bytes: try XCTUnwrap(context.data), count: 480 * 120).contains { $0 != 0 })
    }

    func testStillsShowSignatureFeaturesEvenBeforeTheirAnimationStarts() {
        XCTAssertEqual(pose(.wink).r, 0)
        XCTAssertEqual(pose(.wink).l, 1)
        XCTAssertEqual(pose(.swagger).shades, 1)
        XCTAssertEqual(pose(.plotting).fang, 1)
        XCTAssertEqual(pose(.tongueOut).tongue, 1)
        XCTAssertEqual(pose(.offline).offline, 1)
        XCTAssertEqual(pose(.nailedIt).teeth, 1)
        XCTAssertEqual(pose(.idea).rays, 1)
        XCTAssertEqual(pose(.swagger, at: 0).shades, 0)
        XCTAssertEqual(pose(.plotting, at: 0).fang, 0)
        XCTAssertEqual(pose(.swagger, at: 1.2).shades, 1, accuracy: 0.001)
        XCTAssertEqual(pose(.plotting, at: 1.2).fang, 1)
    }

    func testBlinkDoesNotObscureAnIntentionalWinkOrYawn() {
        let blink = pose(.calm, at: 1.68)
        XCTAssertEqual(blink.blinkLeft, 1)
        XCTAssertEqual(blink.blinkRight, 1)
        XCTAssertEqual(pose(.sleepy, at: 1.68).blinkLeft, 0)
        XCTAssertEqual(pose(.wink, at: 1.68).blinkRight, 0)
        for time in [1.24, 3.0, 5.44] {
            let wink = pose(.wink, at: time)
            XCTAssertEqual(wink.r, 0)
            XCTAssertGreaterThan(wink.l, 0.9)
            XCTAssertEqual(wink.blinkLeft, 0)
        }
    }

    func testReactionsKeepTheirOpeningThenBreatheGlanceAndBlink() {
        for expression in CompanionExpression.allCases {
            for intensity in CompanionIntensity.allCases {
                let opening = CompanionPose.reaction(expression, at: 1.24, intensity: intensity)
                XCTAssertEqual(opening, pose(expression, at: 1.24, intensity: intensity), expression.rawValue)
            }

            let glance = CompanionPose.reaction(expression, at: 2.8)
            let resting = CompanionPose.reaction(expression, at: 4)
            let blink = CompanionPose.reaction(expression, at: 5.29)
            XCTAssertGreaterThan(glance.lookX, resting.lookX, expression.rawValue)
            XCTAssertNotEqual(glance.y, resting.y, expression.rawValue)
            XCTAssertEqual(resting.blinkLeft, 0, accuracy: 1e-6)
            XCTAssertEqual(blink.blinkLeft, 1)
            XCTAssertEqual(blink.blinkRight, 1)
        }
    }

    func testReactionsEaseOutWithoutHoldingOrRepeatingTheAction() {
        let end = CompanionSticker.reactionDuration
        let settling = CompanionPose.reaction(.swagger, at: end - 0.1)
        XCTAssertGreaterThan(settling.shades, 0)
        XCTAssertLessThan(settling.shades, 1)
        XCTAssertEqual(CompanionPose.reaction(.swagger, at: end).shades, 0)
        for time in [5.44, 9.64] {
            XCTAssertEqual(pose(.wink, at: time).r, 0)
            XCTAssertEqual(CompanionPose.reaction(.wink, at: time).r, 1)
            XCTAssertEqual(CompanionPose.reaction(.swagger, at: time).shades, 0)
            XCTAssertEqual(CompanionPose.reaction(.speaking, at: time).opening, 0)
            XCTAssertLessThan(CompanionPose.reaction(.sad, at: time).smile, 0)
            XCTAssertGreaterThan(CompanionPose.reaction(.happy, at: time).smile, 0)
        }
    }

    func testSpeakingLoopsAndIntensityChangesAmplitudeWithoutRetiming() {
        for intensity in CompanionIntensity.allCases {
            let peak = pose(.speaking, at: 0.1, intensity: intensity)
            XCTAssertEqual(peak.opening, pose(.speaking, at: 2.42, intensity: intensity).opening, accuracy: 1e-8)
            XCTAssertEqual(pose(.speaking, at: 0.56, intensity: intensity).opening, 0)
        }
        let subtle = pose(.speaking, at: 0.1, intensity: .subtle)
        let natural = pose(.speaking, at: 0.1, intensity: .natural)
        let exaggerated = pose(.speaking, at: 0.1, intensity: .exaggerated)
        XCTAssertLessThan(subtle.opening, natural.opening)
        XCTAssertLessThan(natural.opening, exaggerated.opening)
    }

    func testSneakingFitsSquareAndReturnsFromTheEdge() {
        for frame in 0...252 {
            let sneak = pose(.sneaking, at: Double(frame) / 60)
            XCTAssertLessThanOrEqual(abs(sneak.x), 28)
            XCTAssertGreaterThanOrEqual(sneak.size, 0.84)
        }
        XCTAssertGreaterThan(pose(.sneaking, at: 1).x, 25)
        XCTAssertEqual(pose(.sneaking, at: 3).x, 0, accuracy: 0.001)
    }

    func testInterpolationClampsEndpointsAndBlendsBodyFaceAndAccents() {
        let start = CompanionPose(x: -8, l: 0, blinkLeft: 1)
        let end = CompanionPose(x: 4, opening: 20, fang: 1, blinkRight: 1)
        XCTAssertEqual(start.interpolated(to: end, fraction: -0.1), start)
        XCTAssertEqual(start.interpolated(to: end, fraction: 1.1), end)
        XCTAssertEqual(
            start.interpolated(to: end, fraction: 0.25),
            CompanionPose(x: -5, l: 0.25, opening: 5, fang: 0.25, blinkLeft: 0.75, blinkRight: 0.25)
        )
    }
}

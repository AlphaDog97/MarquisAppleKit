import CoreGraphics
import Foundation

/// A value-only frame. An absent time selects a deliberate key pose for widgets,
/// exported images, and Reduce Motion, even if the animation starts with a windup.
public struct CompanionSticker: Sendable {
    private var pose: CompanionPose
    private let time: Double?
    private let gain: Double

    /// After this point the player can reduce its cadence without stopping the clock.
    public static let reactionDuration: TimeInterval = 2.15

    public init(
        reaction expression: CompanionExpression,
        elapsed: TimeInterval,
        intensity: CompanionIntensity = .exaggerated
    ) {
        time = elapsed
        gain = intensity.gain
        pose = .reaction(expression, at: elapsed, intensity: intensity)
    }

    public init(
        _ expression: CompanionExpression,
        intensity: CompanionIntensity = .exaggerated,
        elapsed: TimeInterval? = nil,
        gaze: CGPoint? = nil,
        pressed: Bool = false
    ) {
        time = elapsed
        gain = intensity.gain
        pose = .sample(expression, time: elapsed, intensity: intensity)
        if let gaze {
            let x = max(-1, min(1, Double(gaze.x)))
            let y = max(-1, min(1, Double(gaze.y)))
            pose.lookX = 21 * x
            pose.lookY = 14 * y
            pose.x = 16 * x
            pose.y = 10 * y
            pose.iris = 1
            pose.roll = x * 8
            pose.mx = x * 7
        }
        if pressed {
            pose.squash += 0.09
            pose.size *= 0.94
            pose.y += 7
        }
    }

    public func transitioning(from previous: Self, progress: Double) -> Self {
        var frame = self
        frame.pose = previous.pose.interpolated(to: pose, fraction: progress)
        return frame
    }

    /// Draw in points with the origin at the top left, just as in a SwiftUI Canvas.
    /// The default renderer paints only the expression, leaving the background transparent.
    public func draw(
        in context: CGContext, size: CGSize, dark: Bool,
        renderer: any CompanionRenderer = CompanionFace()
    ) {
        let side = min(size.width, size.height)
        guard side > 0 else { return }
        context.saveGState()
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.translateBy(x: size.width / 2, y: size.height / 2)
        let compact = side < 64
        let scale = side / (compact ? 238 : 272)
        context.scaleBy(x: scale, y: scale)
        renderer.draw(in: CompanionDrawing(
            context: context, pose: pose, time: time ?? 0, gain: time == nil ? 0 : gain,
            compact: compact, dark: dark
        ))
        context.restoreGState()
    }
}

/// Draw custom artwork and the expression from a single sample of the animation.
public protocol CompanionRenderer: Sendable {
    func draw(in drawing: CompanionDrawing)
}

/// A transparent expression overlay with no host artwork.
public struct CompanionFace: CompanionRenderer {
    public init() {}

    public func draw(in drawing: CompanionDrawing) {
        drawing.applyMotion()
        drawing.drawFace()
    }
}

/// The context is centered and scaled to 272 units per side (238 below 64 points).
/// Use it synchronously, during the renderer callback only.
public struct CompanionDrawing {
    public let context: CGContext
    public fileprivate(set) var pose: CompanionPose
    public let time: Double
    public let gain: Double
    public let compact: Bool
    public let dark: Bool

    /// Customize a local copy to fit different eye and mouth placements.
    public var eyeSpacing: Double {
        get { pose.dist }
        set { pose.dist = newValue }
    }

    public var eyeWidth: Double {
        get { pose.wide }
        set { pose.wide = newValue }
    }

    public var eyeHeight: Double {
        get { pose.high }
        set { pose.high = newValue }
    }

    public var mouthY: Double {
        get { pose.my }
        set { pose.my = newValue }
    }

    /// Draw a dark outline behind gold star eyes on low-contrast backgrounds.
    public var contrastStars = false

    static let ink = rgb(0x241432)
    public static let paper = rgb(0xFFFDFA)
    public static let gold = rgb(0xFFD445)
    static let sweet = rgb(0xFF4779)
    static let water = rgb(0x74EDFF)

    public static func rgb(_ color: UInt32, alpha: CGFloat = 1) -> CGColor {
        CGColor(
            red: CGFloat(color >> 16) / 255,
            green: CGFloat((color >> 8) & 255) / 255,
            blue: CGFloat(color & 255) / 255,
            alpha: alpha
        )
    }

    public func layer(_ draw: () -> Void) {
        context.saveGState()
        draw()
        context.restoreGState()
    }

    public func dot(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double) {
        context.fillEllipse(in: CGRect(x: x - rx, y: y - ry, width: 2 * rx, height: 2 * ry))
    }

    public func line(_ x: Double, _ y: Double, _ endX: Double, _ endY: Double, width: Double) {
        context.setLineWidth(width)
        context.move(to: CGPoint(x: x, y: y))
        context.addLine(to: CGPoint(x: endX, y: endY))
        context.strokePath()
    }

    public func arc(
        _ x: Double, _ y: Double, _ cx: Double, _ cy: Double,
        _ endX: Double, _ endY: Double, width: Double
    ) {
        context.setLineWidth(width)
        context.move(to: CGPoint(x: x, y: y))
        context.addQuadCurve(to: CGPoint(x: endX, y: endY), control: CGPoint(x: cx, y: cy))
        context.strokePath()
    }

    public func glint(_ x: Double, _ y: Double, _ size: Double) {
        layer {
            context.translateBy(x: x, y: y)
            context.scaleBy(x: size, y: size)
            context.move(to: CGPoint(x: 0, y: -13))
            context.addQuadCurve(to: CGPoint(x: 10, y: 0), control: CGPoint(x: 1, y: -1))
            context.addQuadCurve(to: CGPoint(x: 0, y: 13), control: CGPoint(x: 1, y: 1))
            context.addQuadCurve(to: CGPoint(x: -10, y: 0), control: CGPoint(x: -1, y: 1))
            context.addQuadCurve(to: CGPoint(x: 0, y: -13), control: CGPoint(x: -1, y: -1))
            context.fillPath()
        }
    }

    public static let outline = rgb(0x381E54)
    private static let blushPink = rgb(0xFF879F)

    public var sway: Double { sin(1.86 * time) }
    public var beat: Double { sin(5.52 * time) * pose.whistle }
    private var stretch: Double { min(0.1, max(-0.08, pose.squash)) }

    /// Apply movement and trailing accents once, before drawing any moving layers.
    public func applyMotion() {
        let wobble = pose.shake * 1.8 * sin(36 * time)
        let x = 0.81 * pose.x + 2.4 * sway + 1.8 * beat + wobble
        let y = 0.59 * pose.y + 2.5 * gain * sin(1.93 * time - 0.35)
        let roll = 0.68 * pose.roll + gain * (0.9 * sin(1.71 * time) + 1.3 * beat)
        let zoom = 1 + (pose.size - 1) * 0.58
        // Keep every tip inside its layout slot, even during a jump or sideways exit.
        let limit = compact ? 115.0 : 135.0
        let fit = min(zoom, (limit - 2) / (112 * (1 + abs(stretch))))
        let dx = max(0, limit - fit * 112 * (1 + stretch))
        let dy = max(0, limit - fit * 112 * (1 - stretch))
        context.translateBy(x: max(-dx, min(dx, x)), y: max(-dy, min(dy, y)))
        context.rotate(by: roll * .pi / 180)
        context.scaleBy(x: fit * (1 + stretch), y: fit * (1 - stretch))
        if pose.dash > 0.02 && !compact {
            context.setStrokeColor(dark ? Self.paper : Self.outline)
            for i in -1...1 {
                let start = i == 0 ? -106.0 : -84.0
                let offset = Double(i) * 16
                line(start, offset, start - (i == 0 ? 28 : 20) * pose.dash, offset + 2, width: 3)
            }
        }
    }

    /// Place the facial features and blush in the current coordinate system.
    public func drawFace(x: Double = 0, y: Double = 0, scale: Double = 0.55, cheek: Double = 55) {
        context.saveGState()
        defer { context.restoreGState() }
        context.translateBy(x: x + 0.105 * pose.lookX, y: y + 0.09 * pose.lookY)
        context.rotate(by: 0.32 * pose.roll * .pi / 180)
        let blush = min(1, pose.blush)
        context.setFillColor(Self.blushPink)
        for side in [-1.0, 1.0] {
            dot(side * (cheek + pose.puff * 3), 13 + pose.lookY * 0.055, 10 + 2 * blush, 5.6 + 1.4 * blush)
        }
        let faceScale = (scale + (compact ? 0.0295 : 0)) * (1 + (pose.size - 1) * 0.34)
        context.scaleBy(x: faceScale * (1 + stretch * 0.25), y: faceScale * (1 - stretch * 0.25))
        face(dark: dark)
    }
}

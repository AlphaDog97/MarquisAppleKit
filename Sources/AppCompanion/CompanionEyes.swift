import CoreGraphics
import Foundation

extension CompanionDrawing {
    // Reuse one contour for open eyes, flat lids, tilted side-eyes, blinks and arcs.
    private static let contour = (0..<40).map { i -> (Double, Double) in
        let angle = Double(i) * .pi / 20
        return (cos(angle), sin(angle))
    }

    func eye(side: Double, blink: Double) {
        let open = min(1.25, max(0, pose.ap * (side < 0 ? pose.l : pose.r))) * (1 - blink)
        let iris = min(1, max(pose.iris, pose.doe))
        let w = 25 + (pose.wide + 4.4 - 25) * min(1, open)
        let h = 5.9 + (pose.high + 4.6 - 5.9) * open
        let cut = min(1, pose.flat) * min(1, open * 4)
        let bend = pose.bend * (1 - blink * 0.2) + blink * 4 + (side > 0 ? 20 * pose.tongue + pose.arch : 0)
        let mark = max(pose.hearts, pose.stars, pose.spiral, pose.squeeze, pose.offline)
        let amount = min(1, max(0, (mark - 0.12) / 0.84)) * (1 - blink)
        context.saveGState()
        defer { context.restoreGState() }
        context.translateBy(x: side * pose.dist + pose.lookX * (0.88 - 0.58 * iris),
                      y: -15 + pose.lookY * (0.96 - 0.59 * iris) + side * pose.slip)

        if pose.blush > 0.02 && !compact {
            layer {
                context.setAlpha(min(1, pose.blush) * 0.8)
                context.setStrokeColor(Self.paper)
                for i in -1...1 {
                    let x = side * 23 + Double(i) * 10
                    line(x, 45, x - 4.5, 53, width: 4)
                }
            }
        }
        if amount < 0.99 {
            layer {
                context.rotate(by: side * pose.tilt * .pi / 180)
                context.scaleBy(x: 1 - 0.93 * amount, y: 1 - 0.93 * amount)
                context.setAlpha(1 - amount)
                let outline = CGMutablePath()
                let cap = min(h, w)
                for (i, point) in Self.contour.enumerated() {
                    let (u, v) = point
                    let thickness = cap * abs(v) + h - cap
                    let band = v < 0 ? -thickness * (1 - 0.86 * cut) : thickness
                    let xy = CGPoint(x: w * u, y: bend * (u * u - 0.43) + band - cut * h * 0.24)
                    if i == 0 { outline.move(to: xy) } else { outline.addLine(to: xy) }
                }
                outline.closeSubpath()
                context.addPath(outline)
                context.fillPath()
                if open > 0.07 {
                    pupil(in: outline, w: w, h: h, side: side, cut: cut, focus: min(1, iris * 1.2),
                          light: min(1, (open - 0.07) * 4) * (1 - amount))
                }
            }
        }
        if amount > 0.01 { eyeSymbol(mark, scale: amount, side: side) }
        if pose.brow > 0.01 {
            layer {
                context.setAlpha(min(pose.brow, 1))
                let clearance = h * (1 - 0.7 * cut) + 12
                let lift = max(h + 11, 47) + pose.browLift + side * pose.raise
                context.translateBy(x: 0, y: -max(clearance, lift))
                context.rotate(by: side * pose.browLean * .pi / 180)
                arc(-20, 0, 0, -2 * pose.browArc, 20, 0, width: compact ? 12 : 10.2)
            }
        }
        if side > 0 && pose.tear > 0.02 {
            let drop = (time * 0.42).truncatingRemainder(dividingBy: 1)
            context.translateBy(x: w * 0.6, y: h + 5 + 13 * drop * drop)
            droplet(scale: pose.tear * 0.7)
        }
    }

    private func pupil(in outline: CGPath, w: Double, h: Double, side: Double,
                       cut: Double, focus: Double, light: Double) {
        let x = min(w * 0.52, max(-w * 0.52, pose.lookX)) - side * pose.doe * 2
        let y = min(h * 0.65, max(-h * (0.65 - 0.78 * cut), pose.lookY + 0.25 * h * cut))
        let radius = w * (0.56 + 0.26 * pose.doe)
        if focus > 0.01 {
            context.setAlpha(light * focus)
            context.addPath(outline)
            context.setLineWidth(compact ? 10 : 8)
            context.strokePath()
        }
        context.addPath(outline)
        context.clip()
        if focus > 0.01 {
            context.setFillColor(Self.paper)
            context.fill(outline.boundingBoxOfPath)
            context.setFillColor(Self.ink)
            dot(x, y, radius, radius * (1.13 + 0.05 * pose.doe))
        }
        let gx = x * focus
        let gy = y * focus - h * 0.21 * (1 - focus)
        let r = w * 0.82 * (1 - focus) + focus * radius
        context.setFillColor(Self.paper)
        context.setAlpha(light * (1 - 0.72 * cut * (1 - focus)))
        let shine = r * (0.27 + 0.054 * pose.doe)
        dot(gx - r * 0.32, gy - r * 0.39, shine, shine)
        if pose.doe > 0.2 {
            context.setAlpha(light * pose.doe)
            dot(gx + r * 0.36, gy + r * 0.52, r * 0.143, r * 0.143)
            glint(gx - r * 0.29, gy + r * 0.52, 0.53)
        }
    }

    private func eyeSymbol(_ mark: Double, scale: Double, side: Double) {
        context.saveGState()
        defer { context.restoreGState() }
        context.setAlpha(scale)
        context.scaleBy(x: scale, y: scale)
        if mark == pose.stars {
            context.rotate(by: side * (0.14 + 0.08 * sin(3 * time)))
            if contrastStars {
                context.setFillColor(Self.ink)
                dot(0, 0, 34, 36)
            }
            context.setFillColor(Self.gold)
            glint(0, 0, 2.92 + 0.14 * cos(5 * time))
            context.setFillColor(Self.paper)
            glint(side * 25, -23, 0.66 + 0.15 * sin(4 * time))
        } else if mark == pose.spiral {
            context.rotate(by: side * time * 2.75)
            context.setLineWidth(compact ? 10 : 8)
            context.move(to: .zero)
            for i in 1...64 {
                let v = Double(i) / 64
                let radius = 2 + 32 * v
                let angle = side * v * 3.8 * .pi
                context.addLine(to: CGPoint(x: radius * cos(angle), y: radius * sin(angle)))
            }
            context.strokePath()
        } else if mark == pose.offline {
            line(-17, -17, 17, 17, width: 10)
            line(-17, 17, 17, -17, width: 10)
        } else if mark == pose.squeeze {
            context.scaleBy(x: side, y: 1)
            line(18, -21, -21, 2, width: 10)
            line(-21, 2, 20, 17, width: 10)
        } else {
            let beat = 1 + 0.048 * sin(time * 4.8)
            context.scaleBy(x: beat, y: beat)
            context.setFillColor(Self.sweet)
            for dir in [-1.0, 1.0] {
                context.move(to: CGPoint(x: 0, y: 26))
                context.addCurve(to: .init(x: 34 * dir, y: -10), control1: .init(x: 5 * dir, y: 25),
                           control2: .init(x: 34 * dir, y: 6))
                context.addCurve(to: .init(x: 0, y: -21), control1: .init(x: 34 * dir, y: -30),
                           control2: .init(x: 12 * dir, y: -36))
                context.closePath()
            }
            context.fillPath()
        }
    }
}

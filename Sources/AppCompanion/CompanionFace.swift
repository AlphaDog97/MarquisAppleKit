import CoreGraphics
import Foundation

extension CompanionDrawing {
    func face(dark: Bool) {
        context.setFillColor(Self.ink)
        context.setStrokeColor(Self.ink)
        eye(side: -1, blink: pose.blinkLeft)
        eye(side: 1, blink: pose.blinkRight)
        if pose.shades > 0.02 { sunglasses() }
        mouth()
        accents(dark: dark)
    }

    private func lipHeight(_ u: Double) -> Double {
        let arch = pose.smile * pow(max(0, 1 - u * u), 1 - 0.42 * min(1, max(0, -pose.smile / 12)))
        let curl = 4 * pose.smile * abs(u) * (1 - abs(u))
        let hook = abs(pose.hook) * pow(max(0, pose.hook < 0 ? -u : u), 2.1)
        return arch * (1 - pose.cat) + curl * pose.cat - hook
    }

    private func mouth() {
        let half = max(4, pose.lip)
        let gap = max(0, pose.opening)
        context.saveGState()
        defer { context.restoreGState() }
        context.translateBy(x: pose.mx + pose.lookX * 0.35, y: pose.my + pose.lookY * 0.38 + abs(pose.hook) * 0.26)
        context.rotate(by: pose.cant * .pi / 180)
        if pose.whistle > 0.02 {
            layer {
                context.setAlpha(min(1, pose.whistle))
                context.scaleBy(x: pose.whistle, y: pose.whistle)
                context.setLineWidth(10)
                context.move(to: .init(x: -8, y: -15))
                context.addCurve(to: .zero, control1: .init(x: 15, y: -19), control2: .init(x: 16, y: -3))
                context.addCurve(to: .init(x: -9, y: 15), control1: .init(x: 14, y: 1), control2: .init(x: 15, y: 18))
                context.strokePath()
            }
            if pose.whistle >= 0.75 { return }
        }
        context.setAlpha(max(0, 1 - pose.whistle))
        context.setLineWidth(gap > 3 ? 8.2 : compact ? 13 : 12)
        let lips = CGMutablePath()
        lips.move(to: .init(x: -half, y: lipHeight(-1)))
        if pose.hook == 0 && pose.cat == 0 && pose.tremble == 0 && pose.wave == 0 && pose.smile >= 0 {
            lips.addQuadCurve(to: .init(x: half, y: 0), control: .init(x: 0, y: 2 * pose.smile))
        } else {
            for i in 1...32 {
                let u = Double(i) / 16 - 1
                let extra = (pose.tremble + pose.wave) * sin(2 * .pi * u) * (1 - u * u)
                lips.addLine(to: CGPoint(x: half * u, y: lipHeight(u) + extra))
            }
        }
        if gap > 0.6 {
            for i in stride(from: 32, through: 0, by: -1) {
                let u = Double(i) / 16 - 1
                let y = lipHeight(u) + gap * pow(1 - u * u, 0.58)
                lips.addLine(to: CGPoint(x: half * u, y: y))
            }
            lips.closeSubpath()
            context.setFillColor(pose.teeth > 0.15 ? Self.paper : Self.ink)
            context.addPath(lips)
            context.fillPath()
            if pose.teeth > 0.15 {
                for u in [-0.53, 0, 0.53] {
                    let y = lipHeight(u)
                    line(half * u, y, half * u * 0.94, y + gap * pow(1 - u * u, 0.58), width: 2.8)
                }
            } else if pose.tongue < 0.02 && gap > 17 {
                layer {
                    context.addPath(lips)
                    context.clip()
                    context.setAlpha(min(1, (gap - 17) / 13))
                    context.setFillColor(Self.sweet)
                    dot(1, pose.smile + gap + 1, half * 0.68, gap * 0.42)
                }
            }
        }
        context.addPath(lips)
        context.strokePath()
        if pose.fang > 0.05 {
            context.setLineWidth(4.6)
            context.setFillColor(Self.paper)
            for side in [-1.0, 1.0] {
                context.move(to: .init(x: side * half * 0.54, y: lipHeight(side * 0.54)))
                context.addLine(to: .init(x: side * half * 0.73, y: lipHeight(side * 0.73) + 16 * pose.fang))
                context.addLine(to: .init(x: side * half * 0.9, y: lipHeight(side * 0.9)))
                context.closePath()
                context.drawPath(using: .fillStroke)
            }
        }
        if pose.glint > 0.02 {
            let x = half + (pose.hook > 0 ? -3 : 6)
            context.setFillColor(Self.gold)
            glint(x, lipHeight(1) - 3, pose.glint)
            context.setFillColor(Self.paper)
            glint(x, lipHeight(1) - 3, pose.glint * 0.47)
        }
        if pose.tongue > 0.02 {
            context.translateBy(x: 6, y: pose.smile + gap - 3)
            context.rotate(by: -0.12)
            context.scaleBy(x: 1, y: pose.tongue)
            context.setFillColor(Self.sweet)
            context.move(to: .init(x: -13, y: 0))
            context.addQuadCurve(to: .init(x: 14, y: -1), control: .init(x: 0, y: 4))
            context.addCurve(to: .init(x: -13, y: 0), control1: .init(x: 16, y: 34), control2: .init(x: -13, y: 38))
            context.fillPath()
            context.setAlpha(0.3)
            line(1, 2, 1, 11, width: 3)
        }
    }

    private func sunglasses() {
        let drop = min(pose.shades, 1)
        context.saveGState()
        defer { context.restoreGState() }
        context.translateBy(x: pose.lookX * 0.45, y: -16 - 145 * (1 - drop))
        context.rotate(by: -0.16 * (1 - drop))
        context.setAlpha(drop)
        line(-117, -22, 117, -22, width: 8)
        arc(-26, -11, 0, -21, 26, -11, width: 6)
        for side in [-1.0, 1.0] {
            layer {
                context.scaleBy(x: side, y: 1)
                context.move(to: .init(x: 16, y: -22))
                context.addLine(to: .init(x: 113, y: -22))
                context.addCurve(to: .init(x: 69, y: 29), control1: .init(x: 112, y: 8), control2: .init(x: 102, y: 29))
                context.addCurve(to: .init(x: 16, y: -22), control1: .init(x: 34, y: 29), control2: .init(x: 21, y: 15))
                context.drawPath(using: .fillStroke)
                context.setStrokeColor(Self.paper)
                line(63 + side * 13, -12, 63 - side * 9, 15, width: 8)
                line(83 + side * 13, -12, 83 - side * 3, 7, width: 4)
            }
        }
    }

    func droplet(scale: Double) {
        layer {
            context.scaleBy(x: scale, y: scale)
            context.setFillColor(Self.water)
            context.move(to: .init(x: 0, y: -20))
            context.addCurve(to: .init(x: 14, y: 9), control1: .init(x: 6, y: -11), control2: .init(x: 14, y: 0))
            context.addCurve(to: .init(x: -14, y: 9), control1: .init(x: 14, y: 27), control2: .init(x: -14, y: 27))
            context.addQuadCurve(to: .init(x: 0, y: -20), control: .init(x: -14, y: 0))
            context.fillPath()
            context.setFillColor(Self.paper)
            dot(-6, 8, 2.8, 4.3)
        }
    }

    private func accents(dark: Bool) {
        if pose.wind > 0.02 {
            layer {
                context.setAlpha(min(1, pose.wind))
                context.translateBy(x: pose.mx + 46 + 26 * (1 - pose.wind), y: pose.my + 5)
                arc(0, -5, 29, -10, 39, -18, width: 5)
                arc(4, 6, 32, 5, 48, 14, width: 5)
            }
        }
        if pose.sweat > 0.02 {
            layer {
                context.translateBy(x: 116, y: -54 + 23 * (1 - pose.sweat))
                context.rotate(by: 0.18)
                droplet(scale: pose.sweat)
            }
        }
        if pose.puff > 0.02 {
            for side in [-1.0, 1.0] {
                layer {
                    context.scaleBy(x: side, y: 1)
                    context.translateBy(x: 45 + 10 * pose.puff, y: 41)
                    arc(0, -13, 27 * pose.puff, 0, -2, 15, width: 5)
                }
            }
            layer {
                context.translateBy(x: 122, y: -65)
                context.setStrokeColor(Self.sweet)
                context.setAlpha(min(1, pose.puff))
                for _ in 0..<4 {
                    arc(4, 15, 3, 4, 15, 4, width: 5)
                    context.rotate(by: .pi / 2)
                }
            }
        }
        if pose.note > 0.02 { whistle(dark: dark) }
        if pose.dots > 0.02 {
            layer {
                context.setFillColor(dark ? Self.paper : Self.ink)
                for i in 0..<3 {
                    let bounce = sin(time * 5.3 - Double(i) * 1.04)
                    context.setAlpha(min(1, pose.dots * (0.75 + 0.25 * bounce)))
                    dot(135 + Double(i) * 18, -103 + 3.4 * bounce, 5, 5)
                }
            }
        }
        if pose.sparks > 0.02 {
            layer {
                context.setFillColor(Self.paper)
                context.setAlpha(min(1, pose.sparks))
                glint(127, -49, 0.96 + sin(time * 4) * 0.18)
                glint(142, -30, 0.46 + cos(time * 4) * 0.12)
                glint(-135, 11, 0.75 + cos(time * 4) * 0.09)
            }
        }
        if pose.rays > 0.02 {
            context.setStrokeColor(Self.gold)
            context.setAlpha(min(1, pose.rays))
            for side in [-1.0, 1.0] {
                for j in 0..<3 {
                    let a = -1 + Double(j) * 0.47
                    let distance = j == 1 ? 34.0 : 25.0
                    line(side * (136 + 10 * cos(a)), -91 + 10 * sin(a),
                         side * (136 + distance * cos(a)), -91 + distance * sin(a), width: 6)
                }
            }
        }
    }

    private func whistle(dark: Bool) {
        for i in 0...1 {
            layer {
                let u = (time / 1.14 + 0.5 * Double(i) + 0.28).truncatingRemainder(dividingBy: 1)
                let up = min(1, max(0, (u - 0.17) / 0.81))
                let x = 22 + 64 * u + 6 * sin(.pi * u)
                let y = 24 - 72 * up * up * (3 - 2 * up) + 3 * sin(2 * .pi * u)
                let size = (i == 0 ? 0.59 : 0.41) * (0.75 + 0.32 * sin(.pi * u))
                context.scaleBy(x: 2.5, y: 2.5)
                context.translateBy(x: x, y: y - 5)
                context.rotate(by: 0.19 + 0.2 * sin(.pi * u * 2))
                context.scaleBy(x: size, y: size)
                context.setAlpha(min(pose.note, u / 0.13, (1 - u) / 0.22, 1))
                let color = dark && y < -14 ? Self.paper : Self.ink
                context.setFillColor(color)
                context.setStrokeColor(color)
                dot(0, 3, 8.2, 6.3)
                line(6, 2, 6, -23, width: 5.3)
                arc(6, -23, 16, -22, 19, -10, width: 5.3)
            }
        }
    }
}

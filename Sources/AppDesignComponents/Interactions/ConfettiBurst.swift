import SwiftUI

/// The canvas extends beyond the label without changing its layout or hit area.
struct ConfettiBurst: View {
    let isCompleted: Bool

    var body: some View {
        KeyframeAnimator(initialValue: 0.0, trigger: isCompleted) { progress in
            Canvas { context, size in
                guard isCompleted, progress > 0, progress < 1 else { return }
                let origin = CGPoint(x: size.width / 2, y: size.height / 2)
                Self.draw(in: context, from: origin, progress: progress)
            }
            // Size the drawing surface itself. The overlay proposes only the button's bounds.
            .frame(width: 400, height: 400)
        } keyframes: { _ in
            MoveKeyframe(0.0)
            LinearKeyframe(1.0, duration: 1.1)
        }
    }

    // Stable velocities keep every piece on one trajectory across redraws.
    nonisolated private static func draw(in context: GraphicsContext, from origin: CGPoint, progress: Double) {
        let colors: [Color] = [.orange, .red, .white, .pink, .yellow]
        let piece = Path(roundedRect: CGRect(x: -2, y: -4, width: 4, height: 8), cornerRadius: 1)

        for index in 0..<24 {
            let t = progress - Double(index % 4) * 0.015
            guard t > 0 else { continue }

            let velocityX = Double(index * 137 % 381) - 190
            let velocityY = 300 + Double(index * 47 % 221)
            var fragment = context
            fragment.opacity = min(1, (1 - progress) * 3)
            fragment.translateBy(
                x: origin.x + velocityX * t,
                y: origin.y - velocityY * t + 390 * t * t
            )
            fragment.rotate(by: .radians(Double(index) + t * Double(8 + index)))
            fragment.scaleBy(x: cos(t * 13 + Double(index)), y: 1)
            fragment.fill(piece, with: .color(colors[index % colors.count]))
        }
    }
}

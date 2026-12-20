import Parallaxer
import SwiftUI

/// Each layer travels farther than the one behind it, using the same input.
struct SunsetView: View {
    let progress: ParallaxProgress

    var body: some View {
        Canvas { context, size in
            // Draw in a 360 × 200 coordinate space with extra scenery on both sides.
            context.scaleBy(x: size.width / 360, y: size.height / 200)
            let sun = progress.value(from: CGFloat(220), to: 210)
            sky(in: context, sun: sun)
            mountains(in: context, offset: progress.value(from: 22, to: -22))
            lake(in: context, sun: sun)
            let hills = Self.hills.offsetBy(dx: progress.value(from: 42, to: -42), dy: 0)
            let foreground = Self.foreground.offsetBy(dx: progress.value(from: 76, to: -76), dy: 0)
            context.fill(hills, with: .color(Color(rgb: 0x49316C)))
            context.fill(foreground, with: .color(Color(rgb: 0x171631)))
        }
        .aspectRatio(1.8, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func sky(in context: GraphicsContext, sun: CGFloat) {
        let horizon = CGRect(x: 0, y: 0, width: 360, height: 136)
        let colors = [Color(rgb: 0x423483), Color(rgb: 0xAD5DA1),
                      Color(rgb: 0xFF897A), Color(rgb: 0xFFCF89)]
        context.fill(Path(horizon), with: .linearGradient(Gradient(colors: colors),
                     startPoint: .zero, endPoint: CGPoint(x: 0, y: 122)))
        let center = CGPoint(x: sun, y: 86)
        context.fill(Path(horizon), with: .radialGradient(
            Gradient(colors: [Color(rgb: 0xFFDE91), .clear]),
            center: center, startRadius: 2, endRadius: 104))
        for i in 0..<42 {
            let x = CGFloat((i * 97) % 360)
            let y = CGFloat((i * i * 19 + i * 7) % 59)
            let d: CGFloat = i.isMultiple(of: 5) ? 1.5 : 0.8
            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)),
                         with: .color(.white.opacity(0.7)))
        }
        context.fill(Path(ellipseIn: CGRect(x: sun - 26, y: 60, width: 52, height: 52)),
                     with: .color(Color(rgb: 0xFFF3C0)))
        for (x, y) in [(111, 49), (126, 44), (136, 55)] {
            var wing = Path()
            wing.move(to: CGPoint(x: x - 5, y: y - 2))
            wing.addQuadCurve(to: CGPoint(x: x, y: y + 1), control: CGPoint(x: x - 2, y: y - 2))
            wing.addQuadCurve(to: CGPoint(x: x + 5, y: y - 2), control: CGPoint(x: x + 2, y: y - 2))
            context.stroke(wing, with: .color(Color(rgb: 0x432753)), lineWidth: 1.1)
        }
    }

    private func mountains(in context: GraphicsContext, offset: CGFloat) {
        var layer = context
        layer.translateBy(x: offset, y: 0)
        let peaks: [(Int, Int)] = [
            (-30, 91), (18, 68), (28, 72), (61, 51), (82, 71), (90, 69),
            (118, 85), (146, 76), (158, 86), (169, 84), (200, 105),
            (221, 99), (237, 101), (262, 80), (272, 82), (301, 57),
            (312, 68), (322, 66), (353, 84), (391, 70), (391, 134), (-30, 134)
        ]
        var ridge = Path()
        ridge.addLines(peaks.map { CGPoint(x: $0.0, y: $0.1) })
        layer.fill(ridge, with: .linearGradient(Gradient(colors: [Color(rgb: 0x773E83),
            Color(rgb: 0xEC8081)]), startPoint: CGPoint(x: 0, y: 48), endPoint: CGPoint(x: 0, y: 132)))
        var light = Path()
        for (x, y, direction) in [(61, 51, 1), (146, 76, 1), (301, 57, -1)] {
            light.move(to: CGPoint(x: x, y: y))
            for (dx, dy) in [(21, 20), (11, 15), (20, 31), (1, 12), (4, 13)] {
                light.addLine(to: CGPoint(x: x + direction * dx, y: y + dy))
            }
            light.closeSubpath()
        }
        layer.fill(light, with: .color(Color(rgb: 0xFF9985).opacity(0.65)))
    }

    private func lake(in context: GraphicsContext, sun: CGFloat) {
        let water = CGRect(x: 0, y: 132, width: 360, height: 68)
        context.fill(Path(water), with: .linearGradient(Gradient(colors: [
            Color(rgb: 0xFFAC89), Color(rgb: 0xA35999), Color(rgb: 0x352859)
        ]), startPoint: water.origin, endPoint: CGPoint(x: 0, y: 202)))
        for i in 0..<23 {
            let width = CGFloat(6 + (i * 17) % 29)
            let x = sun - width / 2 + CGFloat((i * 7) % 13) - 6
            let rect = CGRect(x: x, y: 133 + CGFloat(i * 2), width: width, height: 1)
            context.fill(Path(rect), with: .color(Color(rgb: 0xFFF1AC).opacity(1 - Double(i) / 24)))
        }
    }

    // The silhouettes only translate. Build their paths once, outside slider updates.
    private static let hills = forest(near: false)
    private static let foreground = forest(near: true)

    private static func forest(near: Bool) -> Path {
        var trees = Path()
        var ground = Path()
        ground.move(to: CGPoint(x: -80, y: 220))
        for x in stride(from: -80, through: 440, by: near ? 8 : 4) {
            let distance = abs(CGFloat(x) - 204)
            let ripple = sin(CGFloat(x) * 0.039) * 7 + sin(CGFloat(x) * 0.094) * 2
            let y = (near ? 223 : 160) - distance * (near ? 0.40 : 0.34) + ripple
            let variation = abs(sin(CGFloat(x * x + x) * 0.071))
            let height = (near ? 15 : 4) + (near ? 50 : 11) * variation
            let base = CGPoint(x: CGFloat(x), y: y)
            ground.addLine(to: CGPoint(x: base.x, y: base.y - 2))
            addPine(to: &trees, at: base, height: height)
        }
        ground.addLine(to: CGPoint(x: 440, y: 220))
        ground.closeSubpath()
        ground.addPath(trees)
        return ground
    }

    private static func addPine(to tree: inout Path, at base: CGPoint, height: CGFloat) {
        for i in 0..<5 {
            let y = base.y - height + CGFloat(i) * height * 0.16
            let half = height * (0.07 + CGFloat(i) * 0.022)
            tree.move(to: CGPoint(x: base.x, y: y))
            tree.addLine(to: CGPoint(x: base.x + half, y: y + height * 0.34))
            tree.addLine(to: CGPoint(x: base.x - half, y: y + height * 0.34))
            tree.closeSubpath()
        }
    }
}

extension Color {
    init(rgb: Int) {
        self.init(red: Double(rgb >> 16) / 255, green: Double((rgb >> 8) & 255) / 255,
                  blue: Double(rgb & 255) / 255)
    }
}

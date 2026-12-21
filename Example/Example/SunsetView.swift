import Parallaxer
import SwiftUI

extension SceneObject {
    var color: Color {
        switch self {
        case .sun: return Color(rgb: 0xFFE18C)
        case .peaks: return Color(rgb: 0xFF957B)
        case .birds: return Color(rgb: 0x8CE2FF)
        case .pines: return Color(rgb: 0x69DFC1)
        case .stars: return Color(rgb: 0xC5A4FF)
        case .clouds: return Color(rgb: 0xFFA9D5)
        }
    }
}

/// Geometry in the canvas's 360 × 200 coordinate space.
struct SunsetLayout {
    let sun: CGPoint
    let ridge: CGFloat
    let hills: CGFloat
    let flock: CGPoint
    let trees: CGFloat
    let starOpacity: Double
    let cloudLayerX: CGFloat
    let cloud: CGPoint
    let peakLight: Double
    let pineLight: Double
    static let cloudSpacing: CGFloat = 180
    let wingLift: CGFloat

    init(camera: ParallaxProgress, motion: Visualizer.Scene) {
        // One pan for both tabs. Nearer layers travel farther at every input.
        let pan: CGFloat = camera.value(from: 1, to: -1)
        trees = 66 * pan
        hills = 33 * pan
        flock = CGPoint(x: 119 + 22 * pan, y: 42)
        ridge = 14 * pan
        cloudLayerX = 68 + 8 * pan
        sun = CGPoint(x: 206 + 4 * pan, y: motion[.sun].value(from: 85, to: 68))

        // Identical neighbors take over when Wrap starts a new cycle.
        let drift = motion[.clouds].value(from: 0, to: Self.cloudSpacing)
        cloud = CGPoint(x: cloudLayerX + drift, y: 24)
        peakLight = motion[.peaks].value(from: 0.4, to: 0.8)
        pineLight = motion[.pines].value(from: 0.25, to: 1)
        starOpacity = motion[.stars].morph(with: .clampToUnitInterval).position
        wingLift = motion[.birds].value(from: 5, to: -3)
    }

    func anchor(for object: SceneObject) -> CGPoint {
        switch object {
        case .sun: return CGPoint(x: sun.x, y: sun.y - 24)
        case .peaks: return CGPoint(x: 301 + ridge, y: 58)
        case .birds: return CGPoint(x: flock.x, y: flock.y + 7)
        case .pines: return CGPoint(x: 96 + trees, y: 133)
        case .stars: return CGPoint(x: brightStar.x + 8, y: brightStar.y)
        case .clouds: return cloud
        }
    }

    func labelCenter(for object: SceneObject) -> CGPoint {
        let anchor = anchor(for: object)
        if object == .stars || object == .clouds {
            // Leave the flock visible below the sky labels throughout the pan.
            return CGPoint(x: min(307, anchor.x + 72), y: anchor.y)
        }
        // The sun continues rising past the upper end of the shared window.
        let y = object == .birds ? anchor.y + 29 : max(15, anchor.y - 28)
        return CGPoint(x: min(307, max(53, anchor.x)), y: y)
    }

    let brightStar = CGPoint(x: 154, y: 17)
}

struct SunsetView: View {
    let layout: SunsetLayout
    let highlighted: SceneObject?

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 360, y: size.height / 200)
            sky(in: context, layout: layout)
            mountains(in: context, offset: layout.ridge, light: layout.peakLight)
            lake(in: context, sun: layout.sun.x)
            let hills = Self.hills.offsetBy(dx: layout.hills, dy: 0)
            let foreground = Self.foreground.offsetBy(dx: layout.trees, dy: 0)
            context.fill(hills, with: .color(Color(rgb: 0x3D3A67)))
            // A narrow strip of light on each tree keeps the silhouettes legible.
            context.fill(foreground, with: .color(Color(rgb: 0x244659)))
            var rim = context
            rim.opacity = layout.pineLight
            rim.fill(foreground, with: .linearGradient(
                Gradient(colors: [SceneObject.pines.color, Color(rgb: 0x295669)]),
                startPoint: CGPoint(x: 0, y: 80), endPoint: CGPoint(x: 0, y: 185)))
            context.fill(foreground.offsetBy(dx: -1.5, dy: 3), with: .linearGradient(
                Gradient(colors: [Color(rgb: 0x244659), Color(rgb: 0x14152F)]),
                startPoint: CGPoint(x: 0, y: 76), endPoint: CGPoint(x: 0, y: 190)))
            if let highlighted {
                label(highlighted, in: context)
            }
        }
        .aspectRatio(1.8, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func sky(in context: GraphicsContext, layout: SunsetLayout) {
        let horizon = CGRect(x: 0, y: 0, width: 360, height: 136)
        let colors = [Color(rgb: 0x322873), Color(rgb: 0x975099),
                      Color(rgb: 0xFF897A), Color(rgb: 0xFFCF89)]
        context.fill(Path(horizon), with: .linearGradient(Gradient(colors: colors),
                     startPoint: .zero, endPoint: CGPoint(x: 0, y: 122)))
        let center = layout.sun
        context.fill(Path(horizon), with: .radialGradient(
            Gradient(colors: [Color(rgb: 0xFFDE91), .clear]),
            center: center, startRadius: 2, endRadius: 104))
        if layout.starOpacity > 0 {
            var stars = context
            stars.opacity = layout.starOpacity
            starField(in: stars)
        }
        var mist = context
        mist.opacity = 0.66
        clouds(in: mist, center: layout.cloud)
        context.fill(Path(ellipseIn: CGRect(x: center.x - 26, y: center.y - 26, width: 52, height: 52)),
                     with: .linearGradient(Gradient(colors: [Color(rgb: 0xFFF7C4), SceneObject.sun.color]),
                         startPoint: CGPoint(x: center.x, y: center.y - 20),
                         endPoint: CGPoint(x: center.x, y: center.y + 19)))
        let bird = Self.bird(lift: layout.wingLift)
        for (dx, dy) in [(-17, 5), (0, 0), (15, 7)] {
            let wing = bird.offsetBy(dx: layout.flock.x + CGFloat(dx), dy: layout.flock.y + CGFloat(dy))
            context.stroke(wing, with: .color(Color(rgb: 0x382653)), lineWidth: 3.4)
            context.stroke(wing, with: .color(SceneObject.birds.color), lineWidth: 1.7)
        }
    }

    static func bird(lift: CGFloat) -> Path {
        Path { wing in
            wing.move(to: CGPoint(x: -6, y: -lift))
            wing.addQuadCurve(to: CGPoint(x: 0, y: 1.5), control: CGPoint(x: -2, y: -2))
            wing.addQuadCurve(to: CGPoint(x: 6, y: -lift), control: CGPoint(x: 2, y: -2))
        }
    }

    private func starField(in context: GraphicsContext) {
        for i in 0..<42 {
            let x = CGFloat((i * 97) % 360)
            let y = CGFloat((i * i * 19 + i * 7) % 59)
            let d: CGFloat = i.isMultiple(of: 5) ? 1.5 : 0.8
            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)),
                         with: .color(.white.opacity(0.7)))
        }
        for (x, y) in [(30, 37), (112, 10), (212, 26), (288, 12), (334, 39)] {
            star(in: context, center: CGPoint(x: x, y: y), size: 3.7)
        }
        star(in: context, center: layout.brightStar, size: 5)
    }

    private func star(in context: GraphicsContext, center: CGPoint, size: CGFloat) {
        var star = context
        star.translateBy(x: center.x, y: center.y)
        star.scaleBy(x: size, y: size)
        let tint = SceneObject.stars.color
        star.fill(Path(ellipseIn: CGRect(x: -2.2, y: -2.2, width: 4.4, height: 4.4)),
                  with: .radialGradient(Gradient(colors: [tint.opacity(0.65), .clear]),
                                        center: .zero, startRadius: 0, endRadius: 2.2))
        var light = Path()
        light.addLines([CGPoint(x: 0, y: -1.25), CGPoint(x: 0.22, y: -0.22),
                        CGPoint(x: 1, y: 0), CGPoint(x: 0.22, y: 0.22),
                        CGPoint(x: 0, y: 1.25), CGPoint(x: -0.22, y: 0.22),
                        CGPoint(x: -1, y: 0), CGPoint(x: -0.22, y: -0.22)])
        star.fill(light, with: .color(tint))
    }

    private func clouds(in context: GraphicsContext, center: CGPoint) {
        var shape = Path()
        for (x, y, w, h) in [(-26, -1, 52, 4), (-15, -4, 28, 7), (-8, -7, 16, 9), (8, 6, 22, 1)] {
            shape.addEllipse(in: CGRect(x: x, y: y, width: w, height: h))
        }
        for dx in [-SunsetLayout.cloudSpacing, 0, SunsetLayout.cloudSpacing] {
            var cloud = context
            cloud.translateBy(x: center.x + dx, y: center.y)
            cloud.fill(shape, with: .linearGradient(
                Gradient(colors: [SceneObject.clouds.color, SceneObject.clouds.color.opacity(0.3)]),
                startPoint: CGPoint(x: 0, y: -7), endPoint: CGPoint(x: 0, y: 6)))
        }
    }

    private func mountains(in context: GraphicsContext, offset: CGFloat, light intensity: Double) {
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
        layer.fill(light, with: .color(SceneObject.peaks.color.opacity(intensity)))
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

    private func label(_ object: SceneObject, in context: GraphicsContext) {
        let color = object.color
        let anchor = layout.anchor(for: object)
        let center = layout.labelCenter(for: object)
        var leader = Path()
        leader.move(to: anchor)
        leader.addLine(to: center)
        let ink = Color(rgb: 0x151328)
        context.stroke(leader, with: .color(ink), lineWidth: 3)
        context.stroke(leader, with: .color(color), lineWidth: 1.5)
        let dot = Path(ellipseIn: CGRect(x: anchor.x - 3, y: anchor.y - 3, width: 6, height: 6))
        context.fill(dot, with: .color(color))
        context.stroke(dot, with: .color(ink), lineWidth: 1.5)
        let tag = Path(roundedRect: CGRect(x: center.x - 44, y: center.y - 11, width: 88, height: 22),
                       cornerRadius: 11)
        context.fill(tag, with: .color(ink))
        context.stroke(tag, with: .color(color), lineWidth: 1)
        context.draw(Text(object.effect).font(.system(size: 12, weight: .semibold))
            .foregroundColor(color), at: center)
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

    static func addPine(to tree: inout Path, at base: CGPoint, height: CGFloat) {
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

struct SceneIcon: View {
    let object: SceneObject

    var body: some View {
        Group {
            switch object {
            case .sun: Image(systemName: "sun.max.fill")
            case .stars: Image(systemName: "sparkles")
            case .clouds: Image(systemName: "cloud.fill")
            case .birds:
                SunsetView.bird(lift: 2).applying(.init(scaleX: 1.45, y: 1.45))
                    .offsetBy(dx: 10, dy: 10)
                    .stroke(style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
            case .peaks:
                Path { peaks in
                    peaks.addLines([CGPoint(x: 0, y: 17), CGPoint(x: 8, y: 3),
                                    CGPoint(x: 12, y: 10), CGPoint(x: 15, y: 6), CGPoint(x: 21, y: 17)])
                }
            case .pines:
                Path { trees in
                    SunsetView.addPine(to: &trees, at: CGPoint(x: 6, y: 18), height: 15)
                    SunsetView.addPine(to: &trees, at: CGPoint(x: 13, y: 18), height: 18)
                }
                .stroke(style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            }
        }
        .font(.system(size: 17))
        .frame(width: 20, height: 20)
        .foregroundStyle(object.color)
        .frame(width: 32, height: 32)
        .background(object.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
        .accessibilityLabel(object.rawValue)
    }
}

extension Color {
    init(rgb: Int) {
        self.init(red: Double(rgb >> 16) / 255, green: Double((rgb >> 8) & 255) / 255,
                  blue: Double(rgb & 255) / 255)
    }
}

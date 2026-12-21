import Parallaxer
import SwiftUI

struct CurvePanel: View {
    let window: ParallaxInterval<Double>
    let motion: Visualizer.Scene
    @Binding var selection: SceneObject?
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.verticalSizeClass) private var verticalSize
    @ScaledMetric(relativeTo: .headline) private var nameWidth: CGFloat = 108

    private var stacked: Bool { textSize >= .xxLarge }

    var body: some View {
        VStack(spacing: verticalSize == .compact ? 2 : 6) {
            SceneButton(object: .sun, selection: $selection) {
                SceneIcon(object: .sun)
                let readout = Text(percent(motion[.sun].position))
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(SceneObject.sun.color)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Shared window").font(.headline)
                    Text("\(percent(window.from)) → \(percent(window.to))")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                    if stacked { readout }
                }
                Spacer(minLength: 0)
                if !stacked { readout }
            }
            .background(SceneObject.sun.color.opacity(0.07), in: RoundedRectangle(cornerRadius: 14))
            .accessibilityLabel("Shared window, \(percent(window.from)) to \(percent(window.to)), Sun")
            .accessibilityValue(percent(motion[.sun].position))

            scale

            ForEach(Visualizer.Curve.allCases, id: \.self) { curve in
                let output = motion[curve.object]
                let readout = percent(output.position)
                SceneButton(object: curve.object, selection: $selection) {
                    let title = VStack(alignment: .leading, spacing: 1) {
                        Text(curve.rawValue).font(.headline)
                        Text(readout)
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(curve.object.color)
                    }
                    let track = CurveTrack(object: curve.object, output: output)
                    if stacked {
                        VStack(alignment: .leading) {
                            title
                            track
                        }
                    } else {
                        title.frame(width: nameWidth, alignment: .leading)
                        track
                    }
                }
                .accessibilityLabel("\(curve.rawValue), \(curve.object.rawValue)")
                .accessibilityValue(readout)
            }
        }
    }

    private var scale: some View {
        HStack(spacing: 10) {
            if !stacked {
                Text("Output").frame(width: nameWidth, alignment: .leading)
            }
            GeometryReader { geometry in
                let width = geometry.size.width
                ForEach([-50, 0, 100, 150], id: \.self) { tick in
                    Text("\(tick)%")
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(width: max(0, (width - 36) / 4 - 2))
                        .position(x: CurveTrack.center(for: Double(tick) / 100, width: width),
                                  y: geometry.size.height / 2)
                }
            }
            .frame(height: 20)
        }
        .font(.caption.monospacedDigit())
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .foregroundStyle(.white.opacity(0.64))
        .padding(.horizontal, 8)
        .accessibilityHidden(true)
    }

    private func percent(_ position: Double) -> String {
        String(format: "%.4g%%", position * 100)
    }
}

struct CurveTrack: View {
    let object: SceneObject
    let output: ParallaxProgress

    // Reserve room for the icon at both ends. Reverse spans the full −50%…150%.
    static func center(for position: Double, width: CGFloat) -> CGFloat {
        let travel = max(0, width - 36)
        return width / 2 + CGFloat(position - 0.5) * travel / 2
    }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let y = geometry.size.height / 2
            let start = Self.center(for: 0, width: width)
            let end = Self.center(for: 1, width: width)
            Path { path in
                path.move(to: CGPoint(x: Self.center(for: -0.5, width: width), y: y))
                path.addLine(to: CGPoint(x: start, y: y))
                path.move(to: CGPoint(x: end, y: y))
                path.addLine(to: CGPoint(x: Self.center(for: 1.5, width: width), y: y))
            }
            .stroke(.white.opacity(0.25), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [1, 5]))
            Capsule()
                .fill(object.color.opacity(0.42))
                .frame(width: end - start, height: 3)
                .position(x: width / 2, y: y)
            ForEach([0, 1], id: \.self) { tick in
                Capsule()
                    .fill(object.color.opacity(0.8))
                    .frame(width: 2, height: 9)
                    .position(x: tick == 0 ? start : end, y: y)
            }
            SceneIcon(object: object)
                .clipShape(Circle())
                .background(Color(rgb: 0x191828), in: Circle())
                .overlay(Circle().strokeBorder(object.color.opacity(0.45)))
                .position(x: Self.center(for: output.position, width: width), y: y)
        }
        .frame(height: 36)
        .accessibilityHidden(true)
    }
}

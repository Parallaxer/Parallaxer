import Parallaxer
import SwiftUI

struct CurvePanel: View {
    let progress: ParallaxProgress
    let window: ParallaxInterval<Double>
    let motion: Visualizer.Scene
    @Binding var selection: SceneObject?
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .headline) private var nameWidth: CGFloat = 96
    @ScaledMetric(relativeTo: .subheadline) private var readoutWidth: CGFloat = 70

    var body: some View {
        VStack(spacing: 6) {
            SceneButton(object: .clouds, selection: $selection) {
                Text("Window").font(.headline)
                Text("\(percent(window.from)) → \(percent(window.to))")
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                Text(percent(motion[.clouds].position))
                    .foregroundStyle(SceneObject.clouds.color)
            }
            .font(.subheadline.monospacedDigit())

            ForEach(Visualizer.Curve.allCases, id: \.self) { curve in
                let output = motion[curve.object]
                let color = curve.object.color
                SceneButton(object: curve.object, selection: $selection) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(curve.rawValue)
                            .font(.headline)
                        Text(curve.object.rawValue)
                            .font(.caption)
                            .foregroundStyle(color)
                    }
                    .frame(minWidth: textSize.isAccessibilitySize ? nil : nameWidth, alignment: .leading)
                    Spacer(minLength: 0)
                    if !textSize.isAccessibilitySize {
                        CurvePlot(curve: curve, window: window, input: progress, output: output)
                            .frame(maxWidth: 132)
                            .foregroundStyle(color)
                    }
                    Text(percent(output.position))
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(color)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(width: textSize.isAccessibilitySize ? nil : readoutWidth, alignment: .trailing)
                }
                .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .accessibilityLabel("\(curve.rawValue), \(curve.object.rawValue)")
                .accessibilityValue(percent(output.position))
            }
        }
    }

    private func percent(_ position: Double) -> String {
        String(format: "%.4g%%", position * 100)
    }
}

private struct CurvePlot: View {
    let curve: Visualizer.Curve
    let window: ParallaxInterval<Double>
    let input: ParallaxProgress
    let output: ParallaxProgress

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let point = Self.point(input, output, in: size)
            Trace(curve: curve, window: window, size: size)
            Circle().frame(width: 8, height: 8).position(point)
        }
        .frame(height: 40)
        .accessibilityHidden(true)
    }

    // All plots share a vertical scale of −50%…150% so Reverse can extrapolate.
    private static func point(_ input: ParallaxProgress, _ output: ParallaxProgress,
                              in size: CGSize) -> CGPoint {
        CGPoint(x: input.value(from: 0, to: size.width),
                y: output.value(from: size.height * 0.75, to: size.height * 0.25))
    }

    // Keep the trace independent of the slider. Only the marker follows the input.
    private struct Trace: View {
        let curve: Visualizer.Curve
        let window: ParallaxInterval<Double>
        let size: CGSize

        var body: some View {
            path.stroke(style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .opacity(0.75)
        }

        private var path: Path {
            var path = Path()
            for index in 0...96 {
                let input = ParallaxProgress(position: Double(index) / 96)
                let output = curve.apply(to: input.window(window))
                let point = CurvePlot.point(input, output, in: size)
                // Never connect the two sides of a wrap discontinuity.
                if index == 0 || (curve == .wrap && output.position == 0) {
                    path.move(to: point)
                } else {
                    path.addLine(to: point)
                }
            }
            return path
        }
    }
}

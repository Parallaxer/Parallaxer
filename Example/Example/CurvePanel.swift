import Parallaxer
import SwiftUI

struct CurvePanel: View {
    let progress: ParallaxProgress
    let window: ParallaxInterval<Double>
    @Binding var selection: Visualizer.Curve
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .headline) private var nameWidth: CGFloat = 96
    @ScaledMetric(relativeTo: .subheadline) private var readoutWidth: CGFloat = 70

    var body: some View {
        let local = progress.window(window)
        VStack(spacing: 6) {
            HStack {
                Text("Window").font(.headline)
                Text("\(percent(window.from)) → \(percent(window.to))")
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                Text(percent(local.position))
                    .foregroundStyle((0...1).contains(local.position) ? Color.lavender : Color.peach)
            }
            .font(.subheadline.monospacedDigit())
            .padding(.vertical, 6)
            .accessibilityElement(children: .combine)

            ForEach(Visualizer.Curve.allCases, id: \.self) { curve in
                let output = curve.apply(to: local)
                let selected = selection == curve
                let color = selected ? Color.peach : Color.lavender
                Button {
                    selection = curve
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(selected ? Color.peach : .white.opacity(0.35))
                        Text(curve.rawValue)
                            .font(.headline)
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
                    .padding(.horizontal, 12)
                    .frame(minHeight: 52)
                    .background(selected ? Color.peach.opacity(0.11) : .white.opacity(0.045),
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(curve.rawValue)
                .accessibilityValue(percent(output.position))
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityHint("Uses this curve to move the landscape")
            }
            Text("Tap a curve to move the landscape.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.top, 6)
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

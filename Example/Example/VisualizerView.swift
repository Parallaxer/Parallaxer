import Parallaxer
import SwiftUI

private let peach = Color(rgb: 0xFFAB86)
private let lavender = Color(rgb: 0xBEACFF)

struct VisualizerView: View {
    private static let initialInput = 35.0
    @State private var input = initialInput
    @Environment(\.verticalSizeClass) private var verticalSize
    @Environment(\.dynamicTypeSize) private var textSize
    var fixedInput: Double? = nil

    var body: some View {
        if let visualizer = fixedInput == nil ? Visualizer.interactive : Visualizer.fixed {
            let steps = visualizer.steps(for: fixedInput ?? input)
            if let source = steps.first {
                let scene = scenePanel(range: visualizer.range, progress: source.transform.progress)
                let rows = VStack(spacing: 22) {
                    ForEach(steps, id: \.title) { step in
                        TransformRow(step: step)
                    }
                }
                .padding(.vertical, 6)

                Group {
                    if verticalSize == .compact && !textSize.isAccessibilitySize {
                        HStack(spacing: 32) {
                            scene
                            ScrollView { rows }
                        }
                    } else if textSize.isAccessibilitySize {
                        ScrollView {
                            scene
                            rows
                        }
                    } else {
                        VStack(spacing: 20) {
                            scene
                            ScrollView { rows }
                        }
                        .frame(maxWidth: 540)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .background(Color(rgb: 0x12111F).ignoresSafeArea())
                .preferredColorScheme(.dark)
            }
        }
    }

    private func scenePanel(range: ClosedRange<Double>, progress: ParallaxProgress) -> some View {
        VStack(spacing: 14) {
            HStack {
                Label("Parallaxer", systemImage: "square.3.layers.3d")
                    .font(.system(.title, design: .rounded).bold())
                    .foregroundStyle(.white, lavender)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if fixedInput == nil {
                    Button {
                        input = Self.initialInput
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.headline)
                            .frame(width: 36, height: 36)
                            .background(.white.opacity(0.09), in: Circle())
                            .frame(width: 44, height: 44)
                    }
                    .tint(.white)
                    .accessibilityLabel("Reset input")
                }
            }

            VStack(spacing: 0) {
                SunsetView(progress: progress)
                HStack(spacing: 14) {
                    if let fixedInput = fixedInput {
                        Label("Fixed input", systemImage: "lock.fill")
                        Spacer()
                        Text(String(format: "%.4g of %.4g", fixedInput, range.upperBound))
                    } else {
                        Text("Input")
                        Slider(value: $input, in: range) { Text("Input") }
                            .accessibilityHint("Moves the landscape and updates all five transforms")
                        Text(String(format: "%.4g", input))
                            .foregroundStyle(peach)
                            .frame(minWidth: 46, alignment: .trailing)
                            .accessibilityHidden(true)
                    }
                }
                .tint(peach)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .padding(.horizontal, 16)
                .frame(minHeight: 60)
            }
            .background(Color(rgb: 0x242237))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }
}

struct TransformRow: View {
    let step: Visualizer.Step

    var body: some View {
        let progress = step.transform.progress
        let color = (0...1).contains(progress.position) ? lavender : peach
        VStack(spacing: 7) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(step.title).font(.headline)
                Text(step.detail).font(.subheadline).foregroundStyle(.secondary)
                Spacer(minLength: 0)
                Text(step.readout)
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(color)
                    .multilineTextAlignment(.trailing)
            }
            GeometryReader { geometry in
                let width = geometry.size.width
                Capsule().fill(.white.opacity(0.14))
                    .frame(height: 4)
                    .parallaxEffect(progress: progress) { track, sample in
                        ZStack(alignment: .leading) {
                            track
                            if let x = Self.cursorOffset(for: sample, width: width) {
                                Capsule().fill(color.opacity(0.7))
                                    .frame(width: x + Self.cursorWidth / 2, height: 4)
                                Capsule().fill(color)
                                    .frame(width: Self.cursorWidth, height: 16)
                                    .offset(x: x)
                            }
                        }
                        .frame(height: 16)
                    }
            }
            .frame(height: 16)
        }
        .accessibilityElement(children: .combine)
    }

    private static let cursorWidth: CGFloat = 5

    // Clamp the cursor independently so the readout can still show extrapolation.
    static func cursorOffset(for progress: ParallaxProgress, width: CGFloat) -> CGFloat? {
        guard width.isFinite, width >= cursorWidth, progress.position.isFinite else { return nil }
        return progress.morph(with: .clampToUnitInterval)
            .value(from: 0, to: width - cursorWidth)
    }
}

#Preview("Interactive") {
    VisualizerView()
}

#Preview("Fixed input") {
    VisualizerView(fixedInput: 7)
}

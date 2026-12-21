import Parallaxer
import SwiftUI

extension Color {
    static let peach = Color(rgb: 0xFFAB86)
    static let lavender = Color(rgb: 0xBEACFF)
}

struct VisualizerView: View {
    enum Panel { case transforms, curves }

    private static let initialInput = 35.0
    @State private var input = initialInput
    @State private var curve = Visualizer.Curve.mirror
    @State private var panel: Panel
    @Environment(\.verticalSizeClass) private var verticalSize
    @Environment(\.dynamicTypeSize) private var textSize
    let fixedInput: Double?

    init(fixedInput: Double? = nil, panel: Panel = .transforms) {
        self.fixedInput = fixedInput
        _panel = State(initialValue: panel)
    }

    var body: some View {
        if let visualizer = fixedInput == nil ? Visualizer.interactive : Visualizer.fixed {
            let steps = visualizer.steps(for: fixedInput ?? input)
            if let source = steps.first {
                let progress = source.transform.progress
                let local = progress.window(visualizer.window)
                // Reverse can extrapolate. Only the artwork needs to stay inside the canvas.
                let motion = panel == .curves
                    ? curve.apply(to: local).morph(with: .clampToUnitInterval)
                    : progress
                let scene = scenePanel(range: visualizer.range, progress: motion)
                let picker = Picker("Operators", selection: $panel) {
                    Text("Transforms").tag(Panel.transforms)
                    Text("Curves").tag(Panel.curves)
                }
                .pickerStyle(.segmented)
                let rows = operatorRows(steps: steps, progress: progress, window: visualizer.window)
                let controls = VStack(spacing: 12) {
                    picker
                    ScrollView { rows }
                }

                GeometryReader { space in
                    // A compact window can still be too narrow for two columns.
                    if verticalSize == .compact && space.size.width >= 560 && !textSize.isAccessibilitySize {
                        HStack(spacing: 32) {
                            scene
                            controls
                        }
                    } else if textSize.isAccessibilitySize || verticalSize == .compact {
                        ScrollView {
                            VStack(spacing: 16) {
                                scene
                                picker
                                rows
                            }
                        }
                    } else {
                        VStack(spacing: 16) {
                            scene
                            controls
                        }
                        .frame(maxWidth: 540)
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Color(rgb: 0x12111F).ignoresSafeArea())
                .preferredColorScheme(.dark)
            }
        }
    }

    @ViewBuilder
    private func operatorRows(steps: [Visualizer.Step], progress: ParallaxProgress,
                              window: ParallaxInterval<Double>) -> some View {
        switch panel {
        case .transforms:
            VStack(spacing: 18) {
                ForEach(steps, id: \.title) { step in
                    TransformRow(step: step)
                }
            }
            .padding(.vertical, 6)
        case .curves:
            CurvePanel(progress: progress, window: window, selection: $curve)
        }
    }

    private func scenePanel(range: ClosedRange<Double>, progress: ParallaxProgress) -> some View {
        VStack(spacing: 14) {
            HStack {
                Label("Parallaxer", systemImage: "square.3.layers.3d")
                    .font(.system(.title, design: .rounded).bold())
                    .foregroundStyle(.white, Color.lavender)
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
                            .accessibilityHint("Moves the landscape and updates the operator readouts")
                        Text(String(format: "%.4g", input))
                            .foregroundStyle(Color.peach)
                            .frame(minWidth: 46, alignment: .trailing)
                            .accessibilityHidden(true)
                    }
                }
                .tint(.peach)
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
        let color = (0...1).contains(progress.position) ? Color.lavender : Color.peach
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

#Preview("Curves") {
    VisualizerView(panel: .curves)
}

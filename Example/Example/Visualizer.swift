import Foundation
import Parallaxer

enum SceneObject: String, CaseIterable {
    case sun = "Sun"
    case peaks = "Peaks"
    case birds = "Birds"
    case pines = "Pines"
    case stars = "Stars"
    case clouds = "Clouds"

    var effect: String {
        switch self {
        case .sun: return "Sun height"
        case .peaks: return "Peak light"
        case .birds: return "Wingbeat"
        case .pines: return "Pine light"
        case .stars: return "Star glow"
        case .clouds: return "Cloud cover"
        }
    }
}

/// Both examples use the same transforms with different input ranges.
struct Visualizer {
    static let interactive = Visualizer(range: 0...100)
    static let fixed = Visualizer(range: 0...10)

    let range: ClosedRange<Double>
    let window: ParallaxInterval<Double>
    private let source: ParallaxInterval<Double>
    private let destination: ParallaxInterval<Double>
    private let focus: ParallaxInterval<Double>

    init?(range: ClosedRange<Double>) {
        guard (range.upperBound - range.lowerBound).isFinite,
              let source = ParallaxInterval(from: range.lowerBound, to: range.upperBound),
              let destination = ParallaxInterval(from: -5.0, to: 15),
              let focus = ParallaxInterval(from: 0.0, to: 10),
              let window = ParallaxInterval(from: 0.25, to: 0.75) else { return nil }
        self.range = range
        self.window = window
        self.source = source
        self.destination = destination
        self.focus = focus
    }

    func steps(for input: Double) -> [Step] {
        guard input.isFinite else { return [] }
        let normalized = ParallaxTransform(interval: source, parallaxValue: input)
        let related = normalized.relate(to: destination)
        let focused = related.focus(on: focus)
        let clamped = focused.morph(with: .clampToUnitInterval)
        // Use the entire input for three beats, then display the result on the 0…10 scale.
        let oscillating = normalized.morph(with: .oscillate(numberOfTimes: 3)).relate(to: focus)

        return [
            Step(title: "Normalize", detail: source.label, transform: normalized, object: .sun),
            Step(title: "Relate", detail: destination.label, transform: related, object: .peaks),
            Step(title: "Focus", detail: focus.label, transform: focused, object: .stars),
            Step(title: "Clamp", detail: "0…1", transform: clamped, object: .pines),
            Step(title: "Oscillate", detail: "× 3", transform: oscillating, object: .birds)
        ]
    }

    /// Compare curves independently, starting from the same windowed progress.
    enum Curve: String, CaseIterable {
        case wrap = "Wrap"
        case mirror = "Mirror"
        case reverse = "Reverse"
        case easeInOut = "Ease In Out"
        case custom = "Custom p²"

        var object: SceneObject {
            switch self {
            case .wrap: return .birds
            case .mirror: return .sun
            case .reverse: return .peaks
            case .easeInOut: return .pines
            case .custom: return .stars
            }
        }

        func apply(to local: ParallaxProgress) -> ParallaxProgress {
            switch self {
            case .wrap:
                return local.morph(with: .wrap)
            case .mirror:
                return local.morph(with: .mirror)
            case .reverse:
                return local.morph(with: .reverse)
            case .easeInOut:
                return local.morph(with: .clampToUnitInterval).morph(with: .easeInOut)
            case .custom:
                return local.morph(with: .clampToUnitInterval).morph(with: .custom { $0 * $0 })
            }
        }
    }

    struct Step {
        let title: String
        let detail: String
        let transform: ParallaxTransform<Double>
        let object: SceneObject

        var readout: String {
            let value = transform.parallaxValue()
            let percentage = transform.position * 100
            guard value.isFinite, percentage.isFinite else { return "—" }
            return String(format: "%.4g (%.4g%%)", value, percentage)
        }
    }

    /// Local effects share the readouts' progress. Camera travel is independent.
    struct Scene {
        private let outputs: [SceneObject: ParallaxProgress]
        private let usesWrappedPhase: Bool

        // Oscillate already describes wing lift. Wrap describes the phase of one beat.
        var wingbeat: ParallaxProgress {
            let birds = self[.birds]
            return usesWrappedPhase ? birds.morph(with: .oscillate(numberOfTimes: 1)) : birds
        }

        init(steps: [Step]) {
            usesWrappedPhase = false
            outputs = Dictionary(uniqueKeysWithValues: steps.map { ($0.object, $0.transform.progress) })
        }

        init(window: ParallaxProgress) {
            usesWrappedPhase = true
            var outputs: [SceneObject: ParallaxProgress] = [.clouds: window]
            for curve in Curve.allCases {
                outputs[curve.object] = curve.apply(to: window)
            }
            self.outputs = outputs
        }

        subscript(_ object: SceneObject) -> ParallaxProgress {
            // Cloud cover on Transforms stays at its midpoint.
            outputs[object] ?? ParallaxProgress(position: 0.5)
        }
    }
}

private extension ParallaxInterval where ValueType == Double {
    var label: String { String(format: "%.4g → %.4g", from, to) }
}

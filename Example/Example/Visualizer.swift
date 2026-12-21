import Foundation
import Parallaxer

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
        let oscillating = clamped.morph(with: .oscillate(numberOfTimes: 3))

        return [
            Step(title: "Normalize", detail: source.label, transform: normalized),
            Step(title: "Relate", detail: destination.label, transform: related),
            Step(title: "Focus", detail: focus.label, transform: focused),
            Step(title: "Clamp", detail: "0…1", transform: clamped),
            Step(title: "Oscillate", detail: "× 3", transform: oscillating)
        ]
    }

    /// Compare curves independently, starting from the same windowed progress.
    enum Curve: String, CaseIterable {
        case wrap = "Wrap"
        case mirror = "Mirror"
        case reverse = "Reverse"
        case easeInOut = "Ease In Out"
        case custom = "Custom p²"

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

        var readout: String {
            let value = transform.parallaxValue()
            let percentage = transform.position * 100
            guard value.isFinite, percentage.isFinite else { return "—" }
            return String(format: "%.4g (%.4g%%)", value, percentage)
        }
    }
}

private extension ParallaxInterval where ValueType == Double {
    var label: String { String(format: "%.4g → %.4g", from, to) }
}

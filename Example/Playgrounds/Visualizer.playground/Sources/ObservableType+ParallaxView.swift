import Parallaxer
import RxSwift

private extension ParallaxInterval {
    var rangeText: String { "\(displayValue(from)) → \(displayValue(to))" }
}

private extension PositionCurve {
    var title: String {
        switch self {
        case .clampToUnitInterval: return "Clamp to 0…1"
        case .oscillate(let cycles): return "Oscillate × \(displayValue(cycles))"
        case .easeInOut: return "Ease in and out"
        case .custom: return "Custom curve"
        }
    }
}

@MainActor
extension ObservableType {
    public func parallax(over interval: ParallaxInterval<Element>, visualizer: ParallaxView)
        -> Observable<ParallaxTransform<Element>> where Element: Parallaxable {
        parallax(over: interval).show(in: visualizer, title: "Normalize   \(interval.rangeText)")
    }

    public func parallaxRelate<T, U: Parallaxable>(
        to interval: ParallaxInterval<U>, visualizer: ParallaxView
    ) -> Observable<ParallaxTransform<U>> where Element == ParallaxTransform<T> {
        parallaxRelate(to: interval).show(in: visualizer, title: "Relate   \(interval.rangeText)")
    }

    public func parallaxFocus<T>(
        on interval: ParallaxInterval<T>, visualizer: ParallaxView
    ) -> Observable<Element> where Element == ParallaxTransform<T> {
        parallaxFocus(on: interval).show(in: visualizer, title: "Focus   \(interval.rangeText)")
    }

    public func parallaxMorph<T>(
        with curve: PositionCurve, visualizer: ParallaxView
    ) -> Observable<Element> where Element == ParallaxTransform<T> {
        parallaxMorph(with: curve).show(in: visualizer, title: curve.title)
    }

    private func show<T>(in visualizer: ParallaxView, title: String)
        -> Observable<Element> where Element == ParallaxTransform<T> {
        let row = visualizer.addRow(title: title)
        // A scheduler per row keeps nested main-thread updates synchronous.
        return observeOn(MainScheduler()).do(onNext: { [weak row] in row?.show($0) })
    }
}

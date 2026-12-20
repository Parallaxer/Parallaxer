import Parallaxer
import RxSwift

@MainActor
extension ObservableType {
    public func parallax(over interval: ParallaxInterval<Element>, visualizer: ParallaxView)
        -> Observable<ParallaxTransform<Element>> where Element: Parallaxable {
        parallax(over: interval).show(in: visualizer, title: "parallax over \(interval)")
    }

    public func parallaxRelate<T, U: Parallaxable>(
        to interval: ParallaxInterval<U>, visualizer: ParallaxView
    ) -> Observable<ParallaxTransform<U>> where Element == ParallaxTransform<T> {
        parallaxRelate(to: interval).show(in: visualizer, title: "relate to \(interval)")
    }

    public func parallaxFocus<T>(
        on interval: ParallaxInterval<T>, visualizer: ParallaxView
    ) -> Observable<Element> where Element == ParallaxTransform<T> {
        parallaxFocus(on: interval).show(in: visualizer, title: "focus on \(interval)")
    }

    public func parallaxMorph<T>(
        with curve: PositionCurve, visualizer: ParallaxView
    ) -> Observable<Element> where Element == ParallaxTransform<T> {
        parallaxMorph(with: curve).show(in: visualizer, title: "morph with \(curve)")
    }

    private func show<T>(in visualizer: ParallaxView, title: String)
        -> Observable<Element> where Element == ParallaxTransform<T> {
        let row = visualizer.addRow(title: title)
        // A scheduler per row keeps nested main-thread updates synchronous.
        return observeOn(MainScheduler()).do(onNext: { [weak row] in row?.show($0) })
    }
}

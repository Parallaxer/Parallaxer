import Combine
#if SWIFT_PACKAGE
import Parallaxer
#endif

extension Publisher where Output: Parallaxable {
    /// Subscribe to the interval first. Once both publishers have emitted,
    /// normalize on each input or interval using the latest value of the other.
    public func parallax(over ranges: AnyPublisher<ParallaxInterval<Output>, Failure>)
        -> AnyPublisher<ParallaxTransform<Output>, Failure> {
        ranges.combineLatest(self) { ParallaxTransform(interval: $0, parallaxValue: $1) }
            .eraseToAnyPublisher()
    }

    /// Subscribe to the interval first. Once both publishers have emitted,
    /// recompute whenever either emits. A `nil` interval yields `nil` even as
    /// inputs change. The next valid interval immediately uses the latest input.
    public func parallax(whenAvailable ranges: AnyPublisher<ParallaxInterval<Output>?, Failure>)
        -> AnyPublisher<ParallaxTransform<Output>?, Failure> {
        ranges.combineLatest(self) { range, input in
            range.map { ParallaxTransform(interval: $0, parallaxValue: input) }
        }.eraseToAnyPublisher()
    }
}

extension Publisher {
    /// Subscribe to the destination first. Once both publishers have emitted,
    /// map the latest position to the latest destination whenever either emits.
    public func parallaxRelate<T, U>(to ranges: AnyPublisher<ParallaxInterval<U>, Failure>)
        -> AnyPublisher<ParallaxTransform<U>, Failure> where Output == ParallaxTransform<T> {
        ranges.combineLatest(self) { $1.relate(to: $0) }.eraseToAnyPublisher()
    }

    /// Subscribe to the curve first. Once both publishers have emitted,
    /// apply the latest curve to the latest transform whenever either emits.
    public func parallaxMorph<T>(with curves: AnyPublisher<PositionCurve, Failure>)
        -> AnyPublisher<Output, Failure> where Output == ParallaxTransform<T> {
        curves.combineLatest(self) { $1.morph(with: $0) }.eraseToAnyPublisher()
    }

    /// Subscribe to the focus interval first. Once both publishers have emitted,
    /// refocus on each transform or interval using the latest value of the other.
    public func parallaxFocus<T>(on ranges: AnyPublisher<ParallaxInterval<T>, Failure>)
        -> AnyPublisher<Output, Failure> where Output == ParallaxTransform<T> {
        ranges.combineLatest(self) { $1.focus(on: $0) }.eraseToAnyPublisher()
    }
}

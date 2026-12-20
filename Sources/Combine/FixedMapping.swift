import Combine
#if SWIFT_PACKAGE
import Parallaxer
#endif

extension Publisher where Output: Parallaxable {
    /// Normalize each input using fixed bounds.
    public func parallax(over interval: ParallaxInterval<Output>)
        -> Publishers.Map<Self, ParallaxTransform<Output>> {
        map { ParallaxTransform(interval: interval, parallaxValue: $0) }
    }
}

extension Publisher {
    /// Read each result without changing the upstream failure type.
    public func parallaxValue<T>() -> AnyPublisher<T, Failure>
        where Output == ParallaxTransform<T> {
        map { $0.parallaxValue() }.eraseToAnyPublisher()
    }

    /// Change output units for every transform.
    public func parallaxRelate<T, U>(to interval: ParallaxInterval<U>)
        -> Publishers.Map<Self, ParallaxTransform<U>> where Output == ParallaxTransform<T> {
        map { $0.relate(to: interval) }
    }

    /// Apply a fixed curve per transform.
    public func parallaxMorph<T>(with curve: PositionCurve)
        -> Publishers.Map<Self, Output> where Output == ParallaxTransform<T> {
        map { $0.morph(with: curve) }
    }

    /// Focus each input in its source units.
    public func parallaxFocus<T>(on interval: ParallaxInterval<T>)
        -> Publishers.Map<Self, Output> where Output == ParallaxTransform<T> {
        map { $0.focus(on: interval) }
    }
}

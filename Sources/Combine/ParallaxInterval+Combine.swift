import Combine
#if SWIFT_PACKAGE
import Parallaxer
#endif

extension AnyPublisher where Failure == ParallaxError {
    /// Wait for both endpoints, then publish the latest interval whenever either changes.
    /// Equal endpoints terminate the stream with `ParallaxError.zeroLengthInterval`.
    public static func interval<T>(from: AnyPublisher<T, Never>, to: AnyPublisher<T, Never>)
        -> Self where Output == ParallaxInterval<T> {
        from.combineLatest(to)
            .tryMap { try ParallaxInterval(from: $0, to: $1) }
            // Both sources are infallible. Equal endpoints are the sole throwing case.
            .mapError { _ in ParallaxError.zeroLengthInterval }
            .eraseToAnyPublisher()
    }

    /// Publish a fixed interval or its validation error.
    public static func interval<T>(from: T, to: T) -> Self where Output == ParallaxInterval<T> {
        interval(from: Just(from).eraseToAnyPublisher(), to: Just(to).eraseToAnyPublisher())
    }
}

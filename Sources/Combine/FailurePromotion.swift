import Combine
#if SWIFT_PACKAGE
import Parallaxer
#endif

extension Publisher where Failure == Never {
    /// Subscribe to intervals first, then normalize on changes to either publisher.
    /// The infallible input adopts the interval publisher's failure type.
    public func parallax<F: Error>(over config: AnyPublisher<ParallaxInterval<Output>, F>)
        -> AnyPublisher<ParallaxTransform<Output>, F> where Output: Parallaxable {
        setFailureType(to: F.self).parallax(over: config)
    }

    /// Subscribe to intervals first and adopt their failure type for the infallible input.
    /// Once both publishers have emitted, a missing interval yields `nil`.
    public func parallax<F: Error>(whenAvailable config: AnyPublisher<ParallaxInterval<Output>?, F>)
        -> AnyPublisher<ParallaxTransform<Output>?, F> where Output: Parallaxable {
        setFailureType(to: F.self).parallax(whenAvailable: config)
    }

    /// Subscribe to destinations first, then remap on changes to either publisher.
    /// The infallible input adopts the destination publisher's failure type.
    public func parallaxRelate<T, U, F: Error>(to config: AnyPublisher<ParallaxInterval<U>, F>)
        -> AnyPublisher<ParallaxTransform<U>, F> where Output == ParallaxTransform<T> {
        setFailureType(to: F.self).parallaxRelate(to: config)
    }

    /// Subscribe to curves first, then reshape progress on changes to either publisher.
    /// The infallible input adopts the curve publisher's failure type.
    public func parallaxMorph<T, F: Error>(with config: AnyPublisher<PositionCurve, F>)
        -> AnyPublisher<Output, F> where Output == ParallaxTransform<T> {
        setFailureType(to: F.self).parallaxMorph(with: config)
    }

    /// Subscribe to focus intervals first, then refocus on changes to either publisher.
    /// The infallible input adopts the interval publisher's failure type.
    public func parallaxFocus<T, F: Error>(on config: AnyPublisher<ParallaxInterval<T>, F>)
        -> AnyPublisher<Output, F> where Output == ParallaxTransform<T> {
        setFailureType(to: F.self).parallaxFocus(on: config)
    }
}

// Keep the setting generic so matching AnyPublisher overloads win when both failures are Never.
extension Publisher {
    /// Subscribe to infallible intervals first and preserve input failures.
    /// Normalize on changes to either publisher once both have emitted.
    public func parallax<C: Publisher>(over config: C)
        -> AnyPublisher<ParallaxTransform<Output>, Failure>
        where Output: Parallaxable, C.Output == ParallaxInterval<Output>, C.Failure == Never {
        parallax(over: config.setFailureType(to: Failure.self).eraseToAnyPublisher())
    }

    /// Subscribe to infallible intervals first and preserve input failures.
    /// Once both publishers have emitted, a missing interval yields `nil`.
    public func parallax<C: Publisher>(whenAvailable config: C)
        -> AnyPublisher<ParallaxTransform<Output>?, Failure>
        where Output: Parallaxable, C.Output == ParallaxInterval<Output>?, C.Failure == Never {
        parallax(whenAvailable: config.setFailureType(to: Failure.self).eraseToAnyPublisher())
    }

    /// Subscribe to infallible destinations first and preserve input failures.
    /// Remap on changes to either publisher once both have emitted.
    public func parallaxRelate<T, U, C: Publisher>(to config: C)
        -> AnyPublisher<ParallaxTransform<U>, Failure>
        where Output == ParallaxTransform<T>, C.Output == ParallaxInterval<U>, C.Failure == Never {
        parallaxRelate(to: config.setFailureType(to: Failure.self).eraseToAnyPublisher())
    }

    /// Subscribe to infallible curves first and preserve input failures.
    /// Reshape progress on changes to either publisher once both have emitted.
    public func parallaxMorph<T, C: Publisher>(with config: C)
        -> AnyPublisher<Output, Failure>
        where Output == ParallaxTransform<T>, C.Output == PositionCurve, C.Failure == Never {
        parallaxMorph(with: config.setFailureType(to: Failure.self).eraseToAnyPublisher())
    }

    /// Subscribe to infallible focus intervals first and preserve input failures.
    /// Refocus on changes to either publisher once both have emitted.
    public func parallaxFocus<T, C: Publisher>(on config: C)
        -> AnyPublisher<Output, Failure>
        where Output == ParallaxTransform<T>, C.Output == ParallaxInterval<T>, C.Failure == Never {
        parallaxFocus(on: config.setFailureType(to: Failure.self).eraseToAnyPublisher())
    }
}

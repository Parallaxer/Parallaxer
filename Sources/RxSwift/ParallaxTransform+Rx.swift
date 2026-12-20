#if SWIFT_PACKAGE
import Parallaxer
#endif
import RxSwift

extension ObservableType {

    /// Read the value of each transform, including extrapolated values.
    /// Use `parallaxMorph(with: .just(.clampToUnitInterval))` first to limit positions to 0 through 1.
    ///
    /// - Returns: An observable that emits one value per transform.
    public func parallaxValue<ValueType>() -> Observable<ValueType>
        where Element == ParallaxTransform<ValueType>
    {
        return map { transform in
            return transform.parallaxValue()
        }
    }

    /// Keep the position and map it to a destination interval of any `Parallaxable` type.
    ///
    /// Subscribes to `newInterval` first. Once both streams have emitted, each update
    /// uses the latest value from the other stream.
    ///
    /// Mapping `Double` 3 on [0, 3] to [0, 6] gives `CGFloat` 6 at the same position, 1.
    ///
    ///     if let bounds = ParallaxInterval<Double>(from: 0, to: 3),
    ///        let destination = ParallaxInterval<CGFloat>(from: 0, to: 6) {
    ///         let receiver = Observable.just(3.0).parallax(over: .just(bounds))
    ///         _ = receiver.parallaxRelate(to: .just(destination))
    ///     }
    ///
    /// - Parameter newInterval: The stream of destination intervals.
    /// - Returns: An observable of transforms at the latest position on the latest destination.
    public func parallaxRelate<ValueType, ResultValueType>(
        to newInterval: Observable<ParallaxInterval<ResultValueType>>)
        -> Observable<ParallaxTransform<ResultValueType>>
        where Element == ParallaxTransform<ValueType>
    {
        return Observable
            .combineLatest(newInterval, self)
            .map { newInterval, transform in
                return transform.relate(to: newInterval)
            }
    }

    /// Apply a curve to the position while keeping the interval.
    ///
    /// Subscribes to `curve` first. Once both streams have emitted, each update
    /// uses the latest value from the other stream.
    ///
    /// Clamping 4 on [0, 3] changes the position from 4/3 to 1 and the value from 4 to 3.
    ///
    ///     if let bounds = ParallaxInterval<Double>(from: 0, to: 3) {
    ///         let receiver = Observable.just(4.0).parallax(over: .just(bounds))
    ///         _ = receiver.parallaxMorph(with: .just(.clampToUnitInterval))
    ///     }
    ///
    /// - Parameter curve: The stream of position curves.
    /// - Returns: An observable of transforms with the latest curve applied.
    public func parallaxMorph<ValueType>(
        with curve: Observable<PositionCurve>)
        -> Observable<ParallaxTransform<ValueType>>
        where Element == ParallaxTransform<ValueType>
    {
        return Observable
            .combineLatest(curve, self)
            .map { curve, transform in
                return transform.morph(with: curve)
            }
    }

    /// Recompute the position on a new interval in the original units.
    /// A scalar retains its value within floating-point precision. A `CGPoint` projects
    /// onto the new line, so the resulting point can change.
    ///
    /// Subscribes to `subinterval` first. Once both streams have emitted, each update
    /// uses the latest value from the other stream.
    ///
    /// Focusing 1 on [0, 4] onto [2, 4] changes the position from 0.25 to −0.5.
    ///
    ///     if let bounds = ParallaxInterval<Double>(from: 0, to: 4),
    ///        let focus = ParallaxInterval<Double>(from: 2, to: 4) {
    ///         let receiver = Observable.just(1.0).parallax(over: .just(bounds))
    ///         _ = receiver.parallaxFocus(on: .just(focus))
    ///     }
    ///
    /// - Parameter subinterval: The stream of intervals in the original units.
    /// - Returns: An observable of transforms with positions recomputed on the latest interval.
    public func parallaxFocus<ValueType>(
        on subinterval: Observable<ParallaxInterval<ValueType>>)
        -> Observable<ParallaxTransform<ValueType>>
        where Element == ParallaxTransform<ValueType>
    {
        return Observable
            .combineLatest(subinterval, self)
            .map { subinterval, transform in
                return transform.focus(on: subinterval)
            }
    }
}

extension ObservableType {
    /// Keep progress on a fixed destination.
    public func parallaxRelate<T, U>(to interval: ParallaxInterval<U>)
        -> Observable<ParallaxTransform<U>> where Element == ParallaxTransform<T> {
        map { $0.relate(to: interval) }
    }

    /// Apply the same curve to every input.
    public func parallaxMorph<T>(with curve: PositionCurve)
        -> Observable<Element> where Element == ParallaxTransform<T> {
        map { $0.morph(with: curve) }
    }

    /// Recompute progress on a fixed interval in the original units.
    public func parallaxFocus<T>(on interval: ParallaxInterval<T>)
        -> Observable<Element> where Element == ParallaxTransform<T> {
        map { $0.focus(on: interval) }
    }
}

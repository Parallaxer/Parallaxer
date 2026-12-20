#if SWIFT_PACKAGE
import Parallaxer
#endif
import RxSwift

extension ObservableType where Element: Parallaxable {

    /// Create a new parallax transform on the given `interval`, with the sequence's element as its
    /// `parallaxValue`.
    ///
    /// Subscribes to `interval` first. Once both streams have emitted, each interval or input
    /// produces a transform using the latest value from the other stream.
    ///
    /// A parallax transform is the result of one or more parallax operations, which can be performed using
    /// any of the following operators:
    ///   - `parallaxRelate(to:)`
    ///   - `parallaxMorph(with:)`
    ///   - `parallaxFocus(on:)`
    ///
    /// A parallax transform can be converted back into a value suitable for the user interface with the
    /// following operator:
    ///   - `parallaxValue()`
    ///
    /// - Parameter interval: An interval over which change is expected to occur.
    /// - Returns: A parallax transform on the given `interval`, with the sequence's element as its
    /// `parallaxValue`.
    public func parallax(
        over interval: Observable<ParallaxInterval<Element>>)
        -> Observable<ParallaxTransform<Element>>
    {
        return Observable
            .combineLatest(interval, self)
            .map(ParallaxTransform.init(interval:parallaxValue:))
    }
}

extension ObservableType where Element: Parallaxable {
    /// Normalize each input using a fixed interval.
    public func parallax(over interval: ParallaxInterval<Element>)
        -> Observable<ParallaxTransform<Element>> {
        map { ParallaxTransform(interval: interval, parallaxValue: $0) }
    }
}

extension ObservableType where Element: Parallaxable {
    /// Subscribes to `intervals` first. After both streams emit, each change produces
    /// a transform or `nil` while the interval is unavailable. A new interval uses
    /// the latest input, including any input received during the gap.
    public func parallax(whenAvailable intervals: Observable<ParallaxInterval<Element>?>)
        -> Observable<ParallaxTransform<Element>?> {
        Observable.combineLatest(intervals, self) { interval, value in
            interval.map { ParallaxTransform(interval: $0, parallaxValue: value) }
        }
    }
}

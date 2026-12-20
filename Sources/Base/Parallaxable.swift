/// Values of a conforming type may be transformed by `ParallaxTransform`.
public protocol Parallaxable: Equatable {
    
    /// Locate a value relative to two distinct endpoints.
    ///
    /// Scalars use `(value - from) / (to - from)`. For `CGPoint`, the position
    /// measures the projection of the point onto the line through the endpoints.
    ///
    /// `ParallaxInterval` rejects equal endpoints. When calling this method
    /// directly, supply distinct endpoints in either order.
    ///
    /// - Parameters:
    ///   - value:  The value to locate.
    ///   - from:   The start of the interval.
    ///   - to:     The end of the interval.
    /// - Returns: A position relative to `from` (0) and `to` (1). Values beyond
    ///   the endpoints can produce positions below 0 or above 1.
    static func position(forValue value: Self, from: Self, to: Self) -> Double
    
    /// Interpolate between the endpoints or extrapolate beyond them.
    ///
    /// Scalars use `from * (1 - position) + to * position`. For `CGPoint`,
    /// the result lies on the line through the endpoints.
    ///
    /// - Parameters:
    ///   - position:   The relative position. Values outside 0 through 1 extrapolate.
    ///   - from:       The start of the interval.
    ///   - to:         The end of the interval.
    /// - Returns: The value at the requested position.
    static func value(atPosition position: Double, from: Self, to: Self) -> Self
}

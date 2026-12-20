/// A position on a typed interval. Use `parallaxValue()` to read the value at that position.
public struct ParallaxTransform<ValueType: Parallaxable>: Equatable {

    /// An interval denoting the bounds of the transform.
    public let interval: ParallaxInterval<ValueType>

    /// Position 0 marks the start and 1 marks the end. Positions outside that range extrapolate.
    public let position: Double

    /// Compute the position of a value relative to an interval.
    /// For `CGPoint`, this projects the input onto the line through the endpoints.
    ///
    /// - Parameter interval: The interval that defines the start and end positions.
    /// - Parameter parallaxValue: The value to locate.
    public init(interval: ParallaxInterval<ValueType>, parallaxValue: ValueType) {
        self.interval = interval
        self.position = interval.position(forValue: parallaxValue)
    }

    /// Internal initializer.
    /// - Parameter interval: The interval on which change is expected to occur.
    /// - Parameter position: The position relative to `interval`, including extrapolated positions.
    init(interval: ParallaxInterval<ValueType>, position: Double) {
        self.interval = interval
        self.position = position
    }
}

extension ParallaxTransform {

    /// Read the value at the current position, extrapolating outside the interval.
    /// Use `morph(with: .clampToUnitInterval)` first to limit positions to 0 through 1.
    public func parallaxValue() -> ValueType {
        return interval.value(atPosition: position)
    }

    /// Keep the position and map it to a destination interval of any `Parallaxable` type.
    ///
    /// Mapping `Double` 3 on [0, 3] to [0, 6] gives `CGFloat` 6 at the same position, 1.
    ///
    ///     if let bounds = ParallaxInterval<Double>(from: 0, to: 3),
    ///        let destination = ParallaxInterval<CGFloat>(from: 0, to: 6) {
    ///         let receiver = ParallaxTransform(interval: bounds, parallaxValue: 3)
    ///         let result = receiver.relate(to: destination)
    ///         print(result.parallaxValue())
    ///     }
    ///
    /// - Parameter newInterval: The destination interval.
    /// - Returns: A transform on `newInterval` with the original position.
    public func relate<ResultValueType>(
        to newInterval: ParallaxInterval<ResultValueType>)
        -> ParallaxTransform<ResultValueType>
    {
        return ParallaxTransform<ResultValueType>(interval: newInterval, position: position)
    }

    /// Apply a curve to the position while keeping the interval.
    ///
    /// Clamping 4 on [0, 3] changes the position from 4/3 to 1 and the value from 4 to 3.
    ///
    ///     if let bounds = ParallaxInterval<Double>(from: 0, to: 3) {
    ///         let receiver = ParallaxTransform(interval: bounds, parallaxValue: 4)
    ///         let result = receiver.morph(with: .clampToUnitInterval)
    ///         print(result.parallaxValue())
    ///     }
    ///
    /// - Parameter curve: The curve to apply to the position.
    /// - Returns: A transform on the original interval with the curve applied.
    public func morph(with curve: PositionCurve) -> ParallaxTransform<ValueType> {
        let transformedPosition = curve.transform(position: position)
        return ParallaxTransform(interval: interval, position: transformedPosition)
    }

    /// Recompute the position on a new interval in the original units.
    /// A scalar retains its value within floating-point precision. A `CGPoint` projects
    /// onto the new line, so the resulting point can change.
    ///
    /// Focusing 1 on [0, 4] onto [2, 4] changes the position from 0.25 to −0.5.
    ///
    ///     if let bounds = ParallaxInterval<Double>(from: 0, to: 4),
    ///        let focus = ParallaxInterval<Double>(from: 2, to: 4) {
    ///         let receiver = ParallaxTransform(interval: bounds, parallaxValue: 1)
    ///         let result = receiver.focus(on: focus)
    ///         print(result.position)
    ///     }
    ///
    /// - Parameter subinterval: The interval on which to locate the current value.
    /// - Returns: A transform whose position is relative to `subinterval`.
    public func focus(
        on subinterval: ParallaxInterval<ValueType>)
        -> ParallaxTransform<ValueType>
    {
        let valueOnPriorInterval = interval.value(atPosition: position)
        let transformedPosition = subinterval.position(forValue: valueOnPriorInterval)
        return ParallaxTransform(interval: subinterval, position: transformedPosition)
    }
}

extension ParallaxTransform: CustomStringConvertible {

    public var description: String {
        return "ParallaxTransform<\( String(describing: ValueType.self))>("
            + "interval: \(interval)"
            + ", position: \(position)"
            + ", parallaxValue: \(parallaxValue())"
            + ")"
    }
}

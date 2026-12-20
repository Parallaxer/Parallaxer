/// A position in unit coordinates. Values outside 0...1 extrapolate.
public struct ParallaxProgress: Equatable {
    public let position: Double

    public init(position: Double) {
        self.position = position
    }

    /// Express this position in the supplied progress coordinates without clamping.
    public func window(_ bounds: ParallaxInterval<Double>) -> Self {
        Self(position: bounds.position(forValue: position))
    }
}

extension ParallaxInterval where ValueType: BinaryFloatingPoint {
    private init() {
        from = 0
        to = 1
    }

    /// The endpoints 0 and 1 are distinct for every floating-point type.
    public static var unit: Self { Self() }
}

extension ParallaxTransform {
    /// Use the stored position without a value round trip.
    public var progress: ParallaxProgress { ParallaxProgress(position: position) }
}

extension ParallaxProgress {
    /// Apply one curve in call order.
    public func morph(with curve: PositionCurve) -> Self {
        Self(position: curve.transform(position: position))
    }

    /// Interpolate a destination. Constant outputs do not need an interval.
    public func value<T: Parallaxable>(from start: T, to end: T) -> T {
        guard start != end else { return start }
        return T.value(atPosition: position, from: start, to: end)
    }
}

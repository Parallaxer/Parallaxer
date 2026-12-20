/// A bidirectional interval which specifies a boundary such that `from` != `to`.
public struct ParallaxInterval<ValueType: Parallaxable>: Equatable {

    /// The first value contained within the interval.
    public let from: ValueType

    /// The last value contained within the interval.
    public let to: ValueType

    /// Create an interval with distinct endpoints in either order.
    ///
    /// - Parameters:
    ///   - from:   The start of the interval.
    ///   - to:     The end of the interval.
    /// - Throws: `ParallaxError.zeroLengthInterval` when the endpoints are equal.
    public init(from: ValueType, to: ValueType) throws {
        guard from != to else {
            throw ParallaxError.zeroLengthInterval
        }
        
        self.from = from
        self.to = to
    }
    
    func position(forValue value: ValueType) -> Double {
        return ValueType.position(forValue: value, from: from, to: to)
    }
    
    func value(atPosition position: Double) -> ValueType {
        return ValueType.value(atPosition: position, from: from, to: to)
    }
}

extension ParallaxInterval: CustomStringConvertible {

    public var description: String {
        return "ParallaxInterval<\(String(describing: ValueType.self))>(from: \(from), to: \(to))"
    }
}

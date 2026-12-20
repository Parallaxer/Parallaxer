/// A bidirectional interval which specifies a boundary such that `from` != `to`.
public struct ParallaxInterval<ValueType: Parallaxable>: Equatable {

    /// The first value contained within the interval.
    public let from: ValueType

    /// The last value contained within the interval.
    public let to: ValueType

    /// Create an interval in either order, returning `nil` if the endpoints compare equal.
    /// Check finiteness and any domain-specific constraints before construction.
    ///
    /// - Parameters:
    ///   - from:   The start of the interval.
    ///   - to:     The end of the interval.
    public init?(from: ValueType, to: ValueType) {
        guard from != to else { return nil }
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

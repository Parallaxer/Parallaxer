import CoreGraphics

extension CGPoint: Parallaxable {
    
    public static func position(forValue value: CGPoint, from: CGPoint, to: CGPoint) -> Double {
        let dx = to.x - from.x
        let dy = to.y - from.y
        if dx == 0 { return Double((value.y - from.y) / dy) }
        if dy == 0 { return Double((value.x - from.x) / dx) }

        // Project with dot(offset, direction) / dot(direction, direction).
        // A power of two keeps the squared length in 1..<8 without rounding
        // ordinary integer coordinates across a wrap boundary.
        let scale = max(abs(dx), abs(dy)).binade
        let x = dx / scale
        let y = dy / scale
        let lengthSquared = x * x + y * y
        let offsetX = value.x - from.x
        let offsetY = value.y - from.y
        let dot = (offsetX / scale) * x + (offsetY / scale) * y
        if dot.isFinite { return Double(dot / lengthSquared) }

        // Scaling a distant point first can overflow even when the projection fits.
        // Each direction component is below 2 in magnitude. Divide by 4 to
        // leave room for both products, then apply the scale after cancellation.
        let quarterDot = (offsetX / 4) * x + (offsetY / 4) * y
        return Double((quarterDot / lengthSquared) / scale * 4)
    }
    
    public static func value(atPosition position: Double, from: CGPoint, to: CGPoint) -> CGPoint {
        // Subtracting a much larger coordinate can erase the smaller endpoint.
        if position == 0 { return from }
        if position == 1 { return to }
        let position = CGFloat(position)
        let b = CGPoint(x: to.x - from.x, y: to.y - from.y)
        return CGPoint(x: from.x + b.x * position, y: from.y + b.y * position)
    }
}

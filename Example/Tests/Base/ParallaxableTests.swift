import Parallaxer
import XCTest

final class ParallaxableTests: XCTestCase {
    
    func testCGFloatType() {
        let from: CGFloat = 8
        let to: CGFloat = 16
        
        XCTAssertEqual(CGFloat.position(forValue: 4, from: from, to: to), -0.5)
        XCTAssertEqual(CGFloat.position(forValue: 8, from: from, to: to), 0)
        XCTAssertEqual(CGFloat.position(forValue: 12, from: from, to: to), 0.5)
        XCTAssertEqual(CGFloat.position(forValue: 16, from: from, to: to), 1)
        XCTAssertEqual(CGFloat.position(forValue: 20, from: from, to: to), 1.5)
        
        XCTAssertEqual(CGFloat.value(atPosition: -0.5, from: from, to: to), 4)
        XCTAssertEqual(CGFloat.value(atPosition: 0, from: from, to: to), 8)
        XCTAssertEqual(CGFloat.value(atPosition: 0.5, from: from, to: to), 12)
        XCTAssertEqual(CGFloat.value(atPosition: 1, from: from, to: to), 16)
        XCTAssertEqual(CGFloat.value(atPosition: 1.5, from: from, to: to), 20)

        XCTAssertNil(ParallaxInterval(from: from, to: from))
        XCTAssertNil(ParallaxInterval(from: to, to: to))
    }
    
    func testCGPointType() {
        let from = CGPoint(x: 8, y: 16)
        let to = CGPoint(x: 16, y: 32)
        
        XCTAssertEqual(CGPoint.position(forValue: CGPoint(x: 4, y: 8), from: from, to: to), -0.5)
        XCTAssertEqual(CGPoint.position(forValue: CGPoint(x: 8, y: 16), from: from, to: to), 0)
        XCTAssertEqual(CGPoint.position(forValue: CGPoint(x: 12, y: 24), from: from, to: to), 0.5)
        XCTAssertEqual(CGPoint.position(forValue: CGPoint(x: 16, y: 32), from: from, to: to), 1)
        XCTAssertEqual(CGPoint.position(forValue: CGPoint(x: 20, y: 40), from: from, to: to), 1.5)
        
        XCTAssertEqual(CGPoint.value(atPosition: -0.5, from: from, to: to), CGPoint(x: 4, y: 8))
        XCTAssertEqual(CGPoint.value(atPosition: 0, from: from, to: to), CGPoint(x: 8, y: 16))
        XCTAssertEqual(CGPoint.value(atPosition: 0.5, from: from, to: to), CGPoint(x: 12, y: 24))
        XCTAssertEqual(CGPoint.value(atPosition: 1, from: from, to: to), CGPoint(x: 16, y: 32))
        XCTAssertEqual(CGPoint.value(atPosition: 1.5, from: from, to: to), CGPoint(x: 20, y: 40))

        XCTAssertNil(ParallaxInterval(from: from, to: from))
        XCTAssertNil(ParallaxInterval(from: to, to: to))
    }
    
    func testDoubleType() {
        let from: Double = 8
        let to: Double = 16
        
        XCTAssertEqual(Double.position(forValue: 4, from: from, to: to), -0.5)
        XCTAssertEqual(Double.position(forValue: 8, from: from, to: to), 0)
        XCTAssertEqual(Double.position(forValue: 12, from: from, to: to), 0.5)
        XCTAssertEqual(Double.position(forValue: 16, from: from, to: to), 1)
        XCTAssertEqual(Double.position(forValue: 20, from: from, to: to), 1.5)
        
        XCTAssertEqual(Double.value(atPosition: -0.5, from: from, to: to), 4)
        XCTAssertEqual(Double.value(atPosition: 0, from: from, to: to), 8)
        XCTAssertEqual(Double.value(atPosition: 0.5, from: from, to: to), 12)
        XCTAssertEqual(Double.value(atPosition: 1, from: from, to: to), 16)
        XCTAssertEqual(Double.value(atPosition: 1.5, from: from, to: to), 20)

        XCTAssertNil(ParallaxInterval(from: from, to: from))
        XCTAssertNil(ParallaxInterval(from: to, to: to))
    }
    
    func testFloatType() {
        let from: Float = 8
        let to: Float = 16
        
        XCTAssertEqual(Float.position(forValue: 4, from: from, to: to), -0.5)
        XCTAssertEqual(Float.position(forValue: 8, from: from, to: to), 0)
        XCTAssertEqual(Float.position(forValue: 12, from: from, to: to), 0.5)
        XCTAssertEqual(Float.position(forValue: 16, from: from, to: to), 1)
        XCTAssertEqual(Float.position(forValue: 20, from: from, to: to), 1.5)
        
        XCTAssertEqual(Float.value(atPosition: -0.5, from: from, to: to), 4)
        XCTAssertEqual(Float.value(atPosition: 0, from: from, to: to), 8)
        XCTAssertEqual(Float.value(atPosition: 0.5, from: from, to: to), 12)
        XCTAssertEqual(Float.value(atPosition: 1, from: from, to: to), 16)
        XCTAssertEqual(Float.value(atPosition: 1.5, from: from, to: to), 20)

        XCTAssertNil(ParallaxInterval(from: from, to: from))
        XCTAssertNil(ParallaxInterval(from: to, to: to))
    }
}

extension ParallaxableTests {
    func testDiagonalPointProgressLandsOnWrapSeams() throws {
        let line = try XCTUnwrap(ParallaxInterval(from: CGPoint.zero, to: CGPoint(x: 1, y: 1)))
        for n in [-1, 0, 1, 2] {
            let point = CGPoint(x: n, y: n)
            let transform = ParallaxTransform(interval: line, parallaxValue: point)
            XCTAssertEqual(transform.position, Double(n))
            XCTAssertEqual(transform.morph(with: .wrap).position, 0)
            XCTAssertEqual(transform.parallaxValue(), point)
        }
        let before = CGFloat(1).nextDown
        let near = ParallaxTransform(interval: line, parallaxValue: CGPoint(x: before, y: before))
        XCTAssertEqual(near.morph(with: .wrap).position, Double(before))
    }

    func testAxisAlignedProjectionIgnoresThePerpendicularCoordinate() {
        let width = CGFloat.leastNormalMagnitude
        let far = CGFloat.greatestFiniteMagnitude
        XCTAssertEqual(CGPoint.position(forValue: CGPoint(x: width, y: far),
                                        from: .zero, to: CGPoint(x: 2 * width, y: 0)), 0.5)
        XCTAssertEqual(CGPoint.position(forValue: CGPoint(x: far, y: width),
                                        from: .zero, to: CGPoint(x: 0, y: 2 * width)), 0.5)
    }

    func testIntegerProjectionsWrapAtTheSeamOnUnequalAxes() throws {
        for (end, point, expected) in [
            (CGPoint(x: 5, y: 4), CGPoint(x: 15, y: 12), 3.0),
            (CGPoint(x: 5, y: 2), CGPoint(x: 1, y: 12), 1.0)
        ] {
            let bounds = try XCTUnwrap(ParallaxInterval(from: CGPoint.zero, to: end))
            let mapped = ParallaxTransform(interval: bounds, parallaxValue: point)
            XCTAssertEqual(mapped.position, expected)
            XCTAssertEqual(mapped.morph(with: .wrap).position, 0)
        }
    }

    func testIntegerProjectionsAcrossDirectedLinesAndPerpendicularOffsets() throws {
        let start = CGPoint(x: 3, y: -5)
        for dx in -16...16 {
            for dy in -16...16 where dx != 0 || dy != 0 {
                // Moving along (-dy, dx) must leave the projected position unchanged.
                func point(along: Int, across: Int) -> CGPoint {
                    CGPoint(x: start.x + CGFloat(dx * along - dy * across),
                            y: start.y + CGFloat(dy * along + dx * across))
                }
                let line = try XCTUnwrap(ParallaxInterval(from: start, to: point(along: 1, across: 0)))
                for n in -8...8 {
                    let expected = point(along: n, across: 0)
                    for shift in [-4, -1, 0, 1, 4] {
                        let input = point(along: n, across: shift)
                        let mapped = ParallaxTransform(interval: line, parallaxValue: input)
                        guard mapped.position == Double(n), mapped.morph(with: .wrap).position == 0,
                              mapped.parallaxValue() == expected else {
                            XCTFail("For \(input) expected position \(n), wrap 0 and point \(expected). "
                                    + "Got \(mapped), wrap \(mapped.morph(with: .wrap).position)")
                            return
                        }
                    }
                }
            }
        }
    }

    func testSubnormalPointDirectionStillDefinesALine() throws {
        let unit = CGFloat.leastNonzeroMagnitude
        let end = CGPoint(x: 3 * unit, y: 4 * unit)
        let line = try XCTUnwrap(ParallaxInterval(from: .zero, to: end))
        // Twice the direction plus one perpendicular step.
        let input = CGPoint(x: 2 * unit, y: 11 * unit)
        let mapped = ParallaxTransform(interval: line, parallaxValue: input)
        XCTAssertEqual(mapped.position, 2)
        XCTAssertEqual(mapped.parallaxValue(), CGPoint(x: 6 * unit, y: 8 * unit))
    }

    func testLargePerpendicularTermsCancelBeforeDividingByAShortSpan() {
        let far = CGFloat.greatestFiniteMagnitude
        let end = CGPoint(x: 0.25, y: 0.25)
        XCTAssertEqual(CGPoint.position(forValue: CGPoint(x: far, y: -far), from: .zero, to: end), 0)
        XCTAssertEqual(CGPoint.position(forValue: CGPoint(x: far / 4, y: far / 4),
                                        from: .zero, to: end), Double(far))
    }

    func testPointProjectionIsIndependentOfScaleAndDirection() throws {
        // (3.5, 0.5) is halfway along (3, 4) plus a perpendicular offset (2, -1.5).
        let scales: [CGFloat] = [.leastNormalMagnitude * 8, 1, .greatestFiniteMagnitude / 8]
        for scale in scales {
            let end = CGPoint(x: 3 * scale, y: 4 * scale)
            let point = CGPoint(x: 3.5 * scale, y: 0.5 * scale)
            for (start, finish) in [(CGPoint.zero, end), (end, CGPoint.zero)] {
                let line = try XCTUnwrap(ParallaxInterval(from: start, to: finish))
                let transform = ParallaxTransform(interval: line, parallaxValue: point)
                let tolerance = 16 * CGFloat.ulpOfOne
                XCTAssertEqual(transform.position, 0.5, accuracy: Double(tolerance), "\(line)")
                XCTAssertEqual(transform.parallaxValue().x / scale, 1.5, accuracy: tolerance)
                XCTAssertEqual(transform.parallaxValue().y / scale, 2, accuracy: tolerance)
            }
        }
    }

    func testPointInterpolationReturnsTheExactEndpointDespiteCancellation() {
        let large = CGPoint(x: 1e20, y: -1e20)
        let small = CGPoint(x: 1, y: -2)
        XCTAssertEqual(ParallaxProgress(position: 1).value(from: large, to: small), small)
        XCTAssertEqual(ParallaxProgress(position: 0).value(from: small, to: large), small)
    }
}

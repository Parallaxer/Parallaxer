import Parallaxer
import XCTest

final class ParallaxTransformTests: XCTestCase {

    // MARK: Source examples

    func testRelateExample() throws {
        let receiver = ParallaxTransform(
            interval: try XCTUnwrap(ParallaxInterval(from: 0, to: 3)),
            parallaxValue: 3)

        let result = receiver
            .relate(to: try XCTUnwrap(ParallaxInterval<CGFloat>(from: 0, to: 6)))
            .parallaxValue()

        XCTAssertEqual(result, 6)
    }

    func testMorphExample() throws {
        let receiver = ParallaxTransform(
            interval: try XCTUnwrap(ParallaxInterval(from: 0, to: 3)),
            parallaxValue: 4)

        let result = receiver
            .morph(with: .clampToUnitInterval)
            .parallaxValue()

        XCTAssertEqual(result, 3)
    }

    func testFocusExample() throws {
        let receiver = ParallaxTransform(
            interval: try XCTUnwrap(ParallaxInterval(from: 0, to: 4)),
            parallaxValue: 1)

        let result = receiver.focus(on: try XCTUnwrap(ParallaxInterval(from: 2, to: 4)))

        XCTAssertEqual(result.position, -0.5)
        XCTAssertEqual(result.parallaxValue(), 1)
    }
}

extension ParallaxTransformTests {
    func testProgressCoordinates() throws {
        XCTAssertEqual(ParallaxInterval<Float>.unit.from, 0)
        XCTAssertEqual(ParallaxInterval<Float>.unit.to, 1)
        XCTAssertEqual(ParallaxInterval<Double>.unit.from, 0)
        XCTAssertEqual(ParallaxInterval<Double>.unit.to, 1)
        XCTAssertEqual(ParallaxInterval<CGFloat>.unit.from, 0)
        XCTAssertEqual(ParallaxInterval<CGFloat>.unit.to, 1)

        let t = ParallaxTransform(interval: ParallaxInterval<Double>.unit, parallaxValue: 1.25)
        XCTAssertEqual(t.progress, ParallaxProgress(position: 1.25))
        let third = ParallaxTransform(interval: ParallaxInterval<Double>.unit, parallaxValue: 1.0 / 3)
        let related = third.relate(to: ParallaxInterval<Float>.unit)
        XCTAssertNotEqual(Double(related.parallaxValue()), third.position)
        XCTAssertEqual(related.progress.position, third.position)

        let input = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 100))
        let focus = try XCTUnwrap(ParallaxInterval<Double>(from: 20, to: 60))
        let window = try XCTUnwrap(ParallaxInterval<Double>(from: 0.2, to: 0.6))
        let source = ParallaxTransform(interval: input, parallaxValue: 30)
        XCTAssertEqual(source.progress.window(window).position,
                       source.focus(on: focus).position, accuracy: 1e-12)

        let a = try XCTUnwrap(ParallaxInterval<Double>(from: 0.2, to: 0.8))
        let b = try XCTUnwrap(ParallaxInterval<Double>(from: 0.25, to: 0.75))
        let flat = try XCTUnwrap(ParallaxInterval<Double>(from: 0.35, to: 0.65))
        let back = try XCTUnwrap(ParallaxInterval<Double>(from: 0.65, to: 0.35))
        for i in -200...200 {
            let p = ParallaxProgress(position: Double(i) / 100)
            let local = p.window(a).window(b).position
            XCTAssertEqual(local, p.window(flat).position, accuracy: 1e-12)
            XCTAssertEqual(local, 1 - p.window(back).position, accuracy: 1e-12)
        }
        XCTAssertNil(ParallaxInterval<Double>(from: 1, to: 1))
    }
}

private struct ClientValue: Parallaxable {
    let x: Double
    static func position(forValue v: Self, from a: Self, to b: Self) -> Double {
        (v.x - a.x) / (b.x - a.x)
    }
    static func value(atPosition p: Double, from a: Self, to b: Self) -> Self {
        // A constant output must bypass this hook.
        XCTAssertNotEqual(a, b)
        return Self(x: a.x + p * (b.x - a.x))
    }
}

extension ParallaxTransformTests {
    func testIntervalUsesClientEquality() {
        XCTAssertNil(ParallaxInterval(from: ClientValue(x: 11), to: ClientValue(x: 11)))
    }

    func testProgressOutputs() throws {
        let active = try XCTUnwrap(ParallaxInterval<Double>(from: 0.25, to: 0.75))
        let samples: [(Double, Double, Double)] = [
            (0, 0, 0), (0.5, -20, 0.5), (1, -40, 1), (1.25, -50, 1)
        ]
        for (input, offset, opacity) in samples + samples.reversed() + [samples[1]] {
            let p = ParallaxProgress(position: input)
            let local = p.window(active).morph(with: .clampToUnitInterval)
            XCTAssertEqual(p.value(from: 0.0, to: -40), offset)
            XCTAssertEqual(local.morph(with: .easeInOut).position, opacity, accuracy: 1e-12)
            XCTAssertEqual(p.position, input)
            XCTAssertEqual(p.value(from: CGFloat(7), to: 7), 7)
            XCTAssertEqual(p.value(from: CGPoint.zero, to: .zero), .zero)
            let v = ClientValue(x: 11)
            XCTAssertEqual(p.value(from: v, to: v), v)
        }
        let mid = ParallaxTransform(interval: ParallaxInterval<Double>.unit, parallaxValue: 0.5)
        let beyond = ParallaxTransform(interval: ParallaxInterval<Double>.unit, parallaxValue: 1.25)
        func compare<T: Parallaxable>(_ a: T, _ b: T) throws {
            let out = try XCTUnwrap(ParallaxInterval(from: a, to: b))
            for transform in [mid, beyond] {
                XCTAssertEqual(transform.progress.value(from: a, to: b),
                               transform.relate(to: out).parallaxValue())
            }
        }
        try compare(Float(10), Float(60))
        try compare(CGFloat(10), CGFloat(60))
        try compare(10.0, 60.0)
        try compare(ClientValue(x: 10), ClientValue(x: 60))
        let a = CGPoint(x: 10, y: 15)
        let b = CGPoint(x: 60, y: 0)
        try compare(a, b)
        XCTAssertEqual(mid.progress.value(from: a, to: b), CGPoint(x: 35, y: 7.5))
        let axis = try XCTUnwrap(ParallaxInterval(from: CGPoint.zero, to: CGPoint(x: 100, y: 0)))
        let t = ParallaxTransform(interval: axis, parallaxValue: CGPoint(x: 50, y: 20))
        XCTAssertEqual(t.parallaxValue(), CGPoint(x: 50, y: 0))
        var calls = 0
        _ = mid.progress.morph(with: .custom { p in
            calls += 1
            return p
        })
        XCTAssertEqual(calls, 1)
    }
}

extension ParallaxTransformTests {
    func testPointFocusProjectsThePreviousResultInsteadOfTheOriginalInput() throws {
        let horizontal = try XCTUnwrap(ParallaxInterval(from: CGPoint.zero, to: CGPoint(x: 8, y: 0)))
        let diagonal = try XCTUnwrap(ParallaxInterval(from: CGPoint(x: 4, y: 4), to: CGPoint.zero))
        let source = ParallaxTransform(interval: horizontal, parallaxValue: CGPoint(x: -4, y: 12))
        let focused = source.focus(on: diagonal)
        XCTAssertEqual(source.parallaxValue(), CGPoint(x: -4, y: 0))
        XCTAssertEqual(focused.position, 1.5)
        XCTAssertEqual(focused.parallaxValue(), CGPoint(x: -2, y: -2))
        XCTAssertEqual(focused.morph(with: .clampToUnitInterval).parallaxValue(), .zero)
    }

    func testAdjacentAndReversedScalarWindowsRetainExtrapolation() throws {
        // The two ULPs immediately above 1 have equal width.
        let a = 1.0, b = a.nextUp, c = b.nextUp
        let forward = try XCTUnwrap(ParallaxInterval(from: a, to: b))
        let reverse = try XCTUnwrap(ParallaxInterval(from: b, to: a))
        for (sample, expected) in [(a, 0.0), (b, 1.0), (c, 2.0)] {
            let p = ParallaxProgress(position: sample)
            XCTAssertEqual(p.window(forward).position, expected)
            XCTAssertEqual(p.window(reverse).position, 1 - expected)
        }
    }
}

import Parallaxer
import XCTest

final class ParallaxTransformTests: XCTestCase {

    // MARK: Source examples

    func testRelateExample() {
        let receiver = ParallaxTransform(
            interval: try! ParallaxInterval(from: 0, to: 3),
            parallaxValue: 3)

        let result = receiver
            .relate(to: try! ParallaxInterval<CGFloat>(from: 0, to: 6))
            .parallaxValue()

        XCTAssertEqual(result, 6)
    }

    func testMorphExample() {
        let receiver = ParallaxTransform(
            interval: try! ParallaxInterval(from: 0, to: 3),
            parallaxValue: 4)

        let result = receiver
            .morph(with: .clampToUnitInterval)
            .parallaxValue()

        XCTAssertEqual(result, 3)
    }

    func testFocusExample() {
        let receiver = ParallaxTransform(
            interval: try! ParallaxInterval(from: 0, to: 4),
            parallaxValue: 1)

        let result = receiver
            .focus(on: try! ParallaxInterval(from: 2, to: 4))
            .parallaxValue()

        XCTAssertEqual(result, 1)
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

        let input = try ParallaxInterval<Double>(from: 0, to: 100)
        let focus = try ParallaxInterval<Double>(from: 20, to: 60)
        let window = try ParallaxInterval<Double>(from: 0.2, to: 0.6)
        let source = ParallaxTransform(interval: input, parallaxValue: 30)
        XCTAssertEqual(source.progress.window(window).position,
                       source.focus(on: focus).position, accuracy: 1e-12)

        let a = try ParallaxInterval<Double>(from: 0.2, to: 0.8)
        let b = try ParallaxInterval<Double>(from: 0.25, to: 0.75)
        let flat = try ParallaxInterval<Double>(from: 0.35, to: 0.65)
        let back = try ParallaxInterval<Double>(from: 0.65, to: 0.35)
        for i in -200...200 {
            let p = ParallaxProgress(position: Double(i) / 100)
            let local = p.window(a).window(b).position
            XCTAssertEqual(local, p.window(flat).position, accuracy: 1e-12)
            XCTAssertEqual(local, 1 - p.window(back).position, accuracy: 1e-12)
        }
        XCTAssertThrowsError(try ParallaxInterval<Double>(from: 1, to: 1))
    }
}

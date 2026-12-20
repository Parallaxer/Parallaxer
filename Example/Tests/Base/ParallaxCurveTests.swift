@testable import Parallaxer
import XCTest

final class PositionCurveTests: XCTestCase {
    
    func testEaseInOutTransform() {
        let ease = PositionCurve.easeInOut
        XCTAssertEqual(ease.transform(position: -1), 1)
        XCTAssertEqual(ease.transform(position: -0.5), 0.5, accuracy: Double(Float.ulpOfOne))
        XCTAssertEqual(ease.transform(position: 0), 0)
        XCTAssertEqual(ease.transform(position: 0.5), 0.5, accuracy: Double(Float.ulpOfOne))
        XCTAssertEqual(ease.transform(position: 1), 1)
    }

    func testClampToUnitIntervalTransform() {
        let clamp = PositionCurve.clampToUnitInterval
        XCTAssertEqual(clamp.transform(position: -1), 0)
        XCTAssertEqual(clamp.transform(position: -0.5), 0, accuracy: Double(Float.ulpOfOne))
        XCTAssertEqual(clamp.transform(position: -0.25), 0, accuracy: Double(Float.ulpOfOne))
        XCTAssertEqual(clamp.transform(position: 0), 0)
        XCTAssertEqual(clamp.transform(position: 0.25), 0.25, accuracy: Double(Float.ulpOfOne))
        XCTAssertEqual(clamp.transform(position: 0.5), 0.5, accuracy: Double(Float.ulpOfOne))
        XCTAssertEqual(clamp.transform(position: 0.75), 0.75, accuracy: Double(Float.ulpOfOne))
        XCTAssertEqual(clamp.transform(position: 1), 1)
        XCTAssertEqual(clamp.transform(position: 1.25), 1, accuracy: Double(Float.ulpOfOne))
        XCTAssertEqual(clamp.transform(position: 1.5), 1, accuracy: Double(Float.ulpOfOne))
        XCTAssertEqual(clamp.transform(position: 2), 1)
    }
    
    func testSingleOscillationTransform() {
        let singleOscillation = PositionCurve.oscillate(numberOfTimes: 1)
        XCTAssertEqual(singleOscillation.transform(position: -1), 0)
        XCTAssertEqual(singleOscillation.transform(position: -0.5), 1.0)
        XCTAssertEqual(singleOscillation.transform(position: 0), 0)
        XCTAssertEqual(singleOscillation.transform(position: 0.5), 1.0)
        XCTAssertEqual(singleOscillation.transform(position: 1), 0)
    }
    
    func testDoubleOscillationTransform() {
        let doubleOscillation = PositionCurve.oscillate(numberOfTimes: 2)
        XCTAssertEqual(doubleOscillation.transform(position: -1), 0)
        XCTAssertEqual(doubleOscillation.transform(position: -0.75), 1.0)
        XCTAssertEqual(doubleOscillation.transform(position: -0.5), 0.0)
        XCTAssertEqual(doubleOscillation.transform(position: -0.25), 1.0)
        XCTAssertEqual(doubleOscillation.transform(position: 0), 0)
        XCTAssertEqual(doubleOscillation.transform(position: 0.25), 1.0)
        XCTAssertEqual(doubleOscillation.transform(position: 0.5), 0.0)
        XCTAssertEqual(doubleOscillation.transform(position: 0.75), 1.0)
        XCTAssertEqual(doubleOscillation.transform(position: 1), 0)
    }
    
    func testCustomTransform() {
        let customLinear = PositionCurve.custom { position in
            return position
        }

        XCTAssertEqual(customLinear.transform(position: -1), -1)
        XCTAssertEqual(customLinear.transform(position: -0.75), -0.75)
        XCTAssertEqual(customLinear.transform(position: -0.5), -0.5)
        XCTAssertEqual(customLinear.transform(position: -0.25), -0.25)
        XCTAssertEqual(customLinear.transform(position: 0), 0)
        XCTAssertEqual(customLinear.transform(position: 0.25), 0.25)
        XCTAssertEqual(customLinear.transform(position: 0.5), 0.5)
        XCTAssertEqual(customLinear.transform(position: 0.75), 0.75)
        XCTAssertEqual(customLinear.transform(position: 1), 1)
    }
}

extension PositionCurveTests {
    func testBoundaryCurves() {
        let rows: [(Double, Double, Double, Double, Double)] = [
            (-0.25, 0, 0.75, 0.25, 1.25), (0, 0, 0, 0, 1),
            (1, 1, 0, 1, 0), (1.25, 1, 0.25, 0.75, -0.25), (2, 1, 0, 0, -1)
        ]
        for (x, clamp, wrap, mirror, reverse) in rows {
            let p = ParallaxProgress(position: x)
            XCTAssertEqual(p.morph(with: .clampToUnitInterval).position, clamp)
            XCTAssertEqual(p.morph(with: .wrap).position, wrap)
            XCTAssertEqual(p.morph(with: .mirror).position, mirror)
            XCTAssertEqual(p.morph(with: .reverse).position, reverse)
        }
        for seam in [-2.0, -1, 0, 1, 2] {
            for x in [seam.nextDown, seam, seam.nextUp] {
                let t = ParallaxTransform(interval: ParallaxInterval<Double>.unit, parallaxValue: x)
                let w = t.morph(with: .wrap).position
                XCTAssertTrue((0.0..<1.0).contains(w))
                let mirrored = t.morph(with: .mirror).position
                XCTAssertTrue((0.0...1.0).contains(mirrored))
                let distance = abs(x - seam)
                XCTAssertEqual(mirrored, Int(seam).isMultiple(of: 2) ? distance : 1 - distance,
                               "Mirroring \(x) near \(seam)")
            }
        }
        XCTAssertEqual(PositionCurve.wrap.transform(position: 1.0.nextDown), 1.0.nextDown)
        XCTAssertEqual(PositionCurve.wrap.transform(position: -Double.leastNonzeroMagnitude), 0)
        XCTAssertEqual(PositionCurve.mirror.transform(position: -Double.leastNonzeroMagnitude),
                       Double.leastNonzeroMagnitude)
        let p = ParallaxProgress(position: 1.1)
        XCTAssertEqual(p.morph(with: .clampToUnitInterval).morph(with: .easeInOut).position, 1)
        XCTAssertEqual(p.morph(with: .easeInOut).morph(with: .clampToUnitInterval).position,
                       0.97553, accuracy: 1e-5)
    }
}

extension PositionCurveTests {
    func testPeriodicCurvesAtLargePositiveAndNegativeSeams() {
        // At 2^52 neighbouring Doubles are separated by half or a whole unit.
        let limit = 1.0 / Double.ulpOfOne
        for (input, wrap, mirror) in [
            (limit.nextDown, 0.5, 0.5), (limit, 0, 0), (limit.nextUp, 0, 1),
            (-limit.nextDown, 0.5, 0.5), (-limit, 0, 0), (-limit.nextUp, 0, 1),
            (Double.greatestFiniteMagnitude, 0, 0), (-Double.greatestFiniteMagnitude, 0, 0)
        ] {
            let p = ParallaxProgress(position: input)
            XCTAssertEqual(p.morph(with: .wrap).position, wrap)
            XCTAssertEqual(p.morph(with: .mirror).position, mirror)
        }
    }

    func testFractionalOscillationAndZeroCycles() {
        for x in [-1.0, -0.5, 0, 0.5, 1, 1.5, 2] {
            let p = ParallaxProgress(position: x)
            let halfCycle = p.morph(with: .oscillate(numberOfTimes: 0.5))
            XCTAssertEqual(halfCycle.position, p.morph(with: .easeInOut).position, accuracy: 1e-12)
            XCTAssertEqual(p.morph(with: .oscillate(numberOfTimes: -0.5)), halfCycle)
            XCTAssertEqual(p.morph(with: .oscillate(numberOfTimes: 0)).position, 0)
        }
    }
}

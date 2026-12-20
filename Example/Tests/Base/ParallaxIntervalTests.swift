@testable import Parallaxer
import XCTest

final class ParallaxIntervalTests: XCTestCase {

    func testValue() throws {
        let interval = try XCTUnwrap(ParallaxInterval(from: 0, to: 10))
        XCTAssertEqual(interval.value(atPosition: 0.5), 5)
        XCTAssertEqual(interval.value(atPosition: 0), 0)
        XCTAssertEqual(interval.value(atPosition: 1), 10)
    }
    
    func testPosition() throws {
        let interval = try XCTUnwrap(ParallaxInterval(from: 0, to: 10))
        XCTAssertEqual(interval.position(forValue: 5), 0.5)
        XCTAssertEqual(interval.position(forValue: 0), 0)
        XCTAssertEqual(interval.position(forValue: 10), 1)
    }
    
    func testValueOnBackwardInterval() throws {
        let interval = try XCTUnwrap(ParallaxInterval(from: 10, to: 0))
        XCTAssertEqual(interval.value(atPosition: 0.5), 5)
        XCTAssertEqual(interval.value(atPosition: 0), 10)
        XCTAssertEqual(interval.value(atPosition: 1), 0)
    }
    
    func testPositionOnBackwardInterval() throws {
        let interval = try XCTUnwrap(ParallaxInterval(from: 10, to: 0))
        XCTAssertEqual(interval.position(forValue: 5), 0.5)
        XCTAssertEqual(interval.position(forValue: 0), 1)
        XCTAssertEqual(interval.position(forValue: 10), 0)
    }
    
    func testValueOnNegativeInterval() throws {
        let interval = try XCTUnwrap(ParallaxInterval(from: -10, to: 0))
        XCTAssertEqual(interval.value(atPosition: 0.5), -5)
        XCTAssertEqual(interval.value(atPosition: 0), -10)
        XCTAssertEqual(interval.value(atPosition: 1), 0)
    }
    
    func testPositionOnNegativeInterval() throws {
        let interval = try XCTUnwrap(ParallaxInterval(from: -10, to: 0))
        XCTAssertEqual(interval.position(forValue: -5), 0.5)
        XCTAssertEqual(interval.position(forValue: 0), 1)
        XCTAssertEqual(interval.position(forValue: -10), 0)
    }
    
    func testValueOnBackwardNegativeInterval() throws {
        let interval = try XCTUnwrap(ParallaxInterval(from: 0, to: -10))
        XCTAssertEqual(interval.value(atPosition: 0.5), -5)
        XCTAssertEqual(interval.value(atPosition: 0), 0)
        XCTAssertEqual(interval.value(atPosition: 1), -10)
    }
    
    func testPositionOnBackwardNegativeInterval() throws {
        let interval = try XCTUnwrap(ParallaxInterval(from: 0, to: -10))
        XCTAssertEqual(interval.position(forValue: -5), 0.5)
        XCTAssertEqual(interval.position(forValue: 0), 0)
        XCTAssertEqual(interval.position(forValue: -10), 1)
    }
    
    func testValueOffInterval() throws {
        let interval = try XCTUnwrap(ParallaxInterval(from: -5, to: 5))
        XCTAssertEqual(interval.value(atPosition: -0.1), -6)
        XCTAssertEqual(interval.value(atPosition: 0), -5)
        XCTAssertEqual(interval.value(atPosition: 1), 5)
        XCTAssertEqual(interval.value(atPosition: 1.1), 6)
    }
    
    func testPositionOffInterval() throws {
        let interval = try XCTUnwrap(ParallaxInterval(from: -5, to: 5))
        XCTAssertEqual(interval.position(forValue: -6), -0.1)
        XCTAssertEqual(interval.position(forValue: -5), 0)
        XCTAssertEqual(interval.position(forValue: 5), 1)
        XCTAssertEqual(interval.position(forValue: 6), 1.1)
    }

    func testEqualEndpointsReturnNil() {
        XCTAssertNil(ParallaxInterval(from: 12.0, to: 12.0))
        XCTAssertNil(ParallaxInterval(from: -0.0, to: 0.0))
        XCTAssertNil(ParallaxInterval(from: CGPoint.zero, to: .zero))
    }

    func testAdjacentEndpointsRemainDistinct() throws {
        let interval = try XCTUnwrap(ParallaxInterval(from: 1.0, to: 1.0.nextUp))
        XCTAssertEqual(interval.from, 1)
        XCTAssertEqual(interval.to, 1.0.nextUp)
    }
}

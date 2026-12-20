import XCTest
import Combine
import Parallaxer
import ParallaxerCombine

private final class DemandProbe: Subscriber {
    typealias Input = Double
    typealias Failure = Never
    var values = [Double]()
    var subscription: Subscription?
    var finished = false
    func receive(subscription: Subscription) { self.subscription = subscription }
    func receive(_ value: Double) -> Subscribers.Demand {
        values.append(value)
        return .none
    }
    func receive(completion: Subscribers.Completion<Never>) { finished = true }
}

final class CombineMappingTests: XCTestCase {
    private func synchronousValues<P: Publisher>(_ stream: P) -> [P.Output] where P.Failure == Never {
        var values = [P.Output]()
        let token = stream.sink { values.append($0) }
        token.cancel()
        return values
    }

    func testFixedDemand() throws {
        let unit = try ParallaxInterval<Double>(from: 0, to: 1)
        let out = try ParallaxInterval<Double>(from: 0, to: 100)
        let middle = try ParallaxInterval<Double>(from: 0.25, to: 0.75)
        let inputs = [0.0, 0.5, 1]
        let root = inputs.publisher.parallax(over: unit)
        XCTAssertEqual(synchronousValues(root.map(\.position)), inputs)
        XCTAssertEqual(synchronousValues(root.parallaxFocus(on: unit).map(\.position)), inputs)
        XCTAssertEqual(synchronousValues(root.parallaxMorph(with: .clampToUnitInterval).map(\.position)), inputs)
        XCTAssertEqual(synchronousValues(root.parallaxRelate(to: out).parallaxValue()), [0, 50, 100])
        let focused = root.parallaxFocus(on: middle)
        XCTAssertEqual(synchronousValues(focused.map(\.position)), [-0.5, 0.5, 1.5])
        XCTAssertEqual(synchronousValues(focused.parallaxMorph(with: .clampToUnitInterval).map(\.position)), inputs)

        var cancelled = false
        let mapped = [0.0, 0.5, 0.5, 1].publisher
            .handleEvents(receiveCancel: { cancelled = true })
            .parallax(over: unit)
            .parallaxMorph(with: .clampToUnitInterval)
            .parallaxFocus(on: unit).parallaxRelate(to: out)
            .parallaxValue()
        let probe = DemandProbe()
        mapped.subscribe(probe)
        let expected = [0.0, 50, 50, 100]
        XCTAssertTrue(probe.values.isEmpty)
        for count in 1...4 {
            probe.subscription?.request(.max(1))
            XCTAssertEqual(probe.values, Array(expected.prefix(count)))
        }
        probe.subscription?.request(.max(1))
        XCTAssertTrue(probe.finished)

        let early = DemandProbe()
        mapped.subscribe(early)
        early.subscription?.request(.max(1))
        XCTAssertFalse(cancelled)
        early.subscription?.cancel()
        XCTAssertTrue(cancelled)
        XCTAssertEqual(early.values, [0])
        XCTAssertFalse(early.finished)
    }

    func testFixedTypesAndErrors() throws {
        enum Fault: Error { case broken }
        let unit = try ParallaxInterval<CGFloat>(from: 0, to: 1)
        let line = try ParallaxInterval(from: CGPoint.zero, to: CGPoint(x: 4, y: 8))
        let percent = try ParallaxInterval<Double>(from: 0, to: 100)
        let source = PassthroughSubject<CGFloat, Fault>()
        let root = source.parallax(over: unit)
        var values = [Double]()
        let live = root.parallaxRelate(to: percent).parallaxValue()
            .sink(receiveCompletion: { _ in }, receiveValue: { values.append($0) })
        let output: AnyPublisher<CGPoint, Fault> = root.parallaxRelate(to: line).parallaxValue()
        var points = [CGPoint]()
        var failed = false
        let token = output.sink(receiveCompletion: {
            if case .failure(.broken) = $0 { failed = true }
        }, receiveValue: { points.append($0) })
        source.send(0.25)
        source.send(0.5)
        source.send(completion: .failure(.broken))
        XCTAssertEqual(values, [25, 50])
        XCTAssertEqual(points, [CGPoint(x: 1, y: 2), CGPoint(x: 2, y: 4)])
        XCTAssertTrue(failed)
        live.cancel()
        token.cancel()
    }
}

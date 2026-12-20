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

extension CombineMappingTests {
    func testStrictFactory() throws {
        let end = PassthroughSubject<Double, Never>()
        let intervals: AnyPublisher<ParallaxInterval<Double>, ParallaxError> =
            .interval(from: Just(0.0).eraseToAnyPublisher(), to: end.eraseToAnyPublisher())
        var endpoints = [Double]()
        var failed = false
        let token = intervals.sink(receiveCompletion: {
            if case .failure(.zeroLengthInterval) = $0 { failed = true }
        }, receiveValue: { endpoints.append($0.to) })
        [100.0, 0, 200].forEach(end.send)
        XCTAssertEqual(endpoints, [100])
        XCTAssertTrue(failed)
        token.cancel()

        let reversed: AnyPublisher<ParallaxInterval<Double>, ParallaxError> = .interval(from: 10, to: 0)
        var fixed = [ParallaxInterval<Double>]()
        var finished = false
        let fixedToken = reversed.sink(receiveCompletion: {
            if case .finished = $0 { finished = true }
        }, receiveValue: { fixed.append($0) })
        XCTAssertEqual(fixed, [try ParallaxInterval(from: 10, to: 0)])
        XCTAssertTrue(finished)
        fixedToken.cancel()

        let start = PassthroughSubject<Double, Never>()
        let changing: AnyPublisher<ParallaxInterval<Double>, ParallaxError> =
            .interval(from: start.eraseToAnyPublisher(), to: end.eraseToAnyPublisher())
        var observed = [ParallaxInterval<Double>]()
        let live = changing.sink(receiveCompletion: { _ in XCTFail("Unexpected completion") },
                                 receiveValue: { observed.append($0) })
        start.send(10)
        XCTAssertTrue(observed.isEmpty)
        end.send(20)
        start.send(15)
        end.send(5)
        XCTAssertEqual(observed, [
            try ParallaxInterval(from: 10, to: 20),
            try ParallaxInterval(from: 15, to: 20),
            try ParallaxInterval(from: 15, to: 5)
        ])
        live.cancel()
    }
}

extension CombineMappingTests {
    func testSynchronousSettings() throws {
        let unit = try ParallaxInterval<Double>(from: 0, to: 1)
        let out = try ParallaxInterval<Double>(from: 0, to: 100)
        let middle = try ParallaxInterval<Double>(from: 0.25, to: 0.75)
        let inputs = [0.0, 0.5, 1]
        let source = inputs.publisher
        let settings = Just(unit).eraseToAnyPublisher()
        let clamp = Just(PositionCurve.clampToUnitInterval).eraseToAnyPublisher()
        let root = source.parallax(over: unit)
        XCTAssertEqual(synchronousValues(source.parallax(over: settings).map(\.position)), inputs)
        XCTAssertEqual(synchronousValues(root.parallaxFocus(on: settings).map(\.position)), inputs)
        XCTAssertEqual(synchronousValues(root.parallaxMorph(with: clamp).map(\.position)), inputs)
        let related = root.parallaxRelate(to: Just(out).eraseToAnyPublisher())
        XCTAssertEqual(synchronousValues(related.parallaxValue()), [0, 50, 100])
        let focused = root.parallaxFocus(on: Just(middle).eraseToAnyPublisher())
        XCTAssertEqual(synchronousValues(focused.map(\.position)), [-0.5, 0.5, 1.5])
        XCTAssertEqual(synchronousValues(focused.parallaxMorph(with: clamp).map(\.position)), inputs)

        let large = try ParallaxInterval<Double>(from: 0, to: 200)
        let changing = [0.1, 0.5].publisher.parallax(over: settings)
            .parallaxRelate(to: [out, large].publisher.eraseToAnyPublisher())
        XCTAssertEqual(synchronousValues(changing.parallaxValue()), [20, 100])
    }

    func testLiveAndDelayed() throws {
        let unit = try ParallaxInterval<Double>(from: 0, to: 1)
        let out = try ParallaxInterval<Double>(from: 0, to: 100)
        let input = PassthroughSubject<Double, Never>()
        let config = PassthroughSubject<ParallaxInterval<Double>, Never>()
        var values = [Double]()
        var inputCancellations = 0
        var configCancellations = 0
        let observer = input.handleEvents(receiveCancel: { inputCancellations += 1 })
            .parallax(over: Just(unit).eraseToAnyPublisher())
            .parallaxRelate(to: config.handleEvents(receiveCancel: {
                configCancellations += 1
            }).eraseToAnyPublisher())
            .parallaxValue().sink { values.append($0) }
        input.send(0.1)
        input.send(0.5)
        XCTAssertTrue(values.isEmpty)
        config.send(out)
        config.send(try ParallaxInterval(from: 0, to: 200))
        XCTAssertEqual(values, [50, 100])
        input.send(0.25)
        observer.cancel()
        input.send(1)
        XCTAssertEqual(values, [50, 100, 50])
        XCTAssertEqual(inputCancellations, 1)
        XCTAssertEqual(configCancellations, 1)

        var liveValues = [Double]()
        let live = input.parallax(over: unit)
            .parallaxRelate(to: config.eraseToAnyPublisher())
            .parallaxValue().sink { liveValues.append($0) }
        config.send(out)
        config.send(completion: .finished)
        input.send(0.25)
        XCTAssertEqual(liveValues, [25])
        live.cancel()
    }

    func testAvailability() throws {
        let input = PassthroughSubject<Double, Never>()
        let ranges = PassthroughSubject<ParallaxInterval<Double>?, Never>()
        var values = [Double?]()
        let token = input.parallax(whenAvailable: ranges.eraseToAnyPublisher())
            .sink { values.append($0?.position) }
        ranges.send(nil)
        XCTAssertTrue(values.isEmpty)
        input.send(20)
        ranges.send(try ParallaxInterval(from: 0, to: 100))
        ranges.send(nil)
        input.send(50)
        ranges.send(try ParallaxInterval(from: 0, to: 200))
        ranges.send(try ParallaxInterval(from: 50, to: 0))
        XCTAssertEqual(values, [nil, 0.2, nil, nil, 0.25, 0])
        token.cancel()
    }
}

extension CombineMappingTests {
    func testMixedFailureTypes() {
        let chain = [0.0, 0.5, 1].publisher
            .parallax(over: .interval(from: 0, to: 1))
            .parallaxFocus(on: .interval(from: 0, to: 1))
            .parallaxMorph(with: Just(.clampToUnitInterval).eraseToAnyPublisher())
            .parallaxRelate(to: .interval(from: 0.0, to: 100))
            .parallaxValue()
        var output = [Double]()
        var finished = false
        let token = chain.sink(receiveCompletion: {
            if case .finished = $0 { finished = true }
        }, receiveValue: { output.append($0) })
        XCTAssertEqual(output, [0, 50, 100])
        XCTAssertTrue(finished)
        token.cancel()

        enum Fault: Error { case offline }
        let config = PassthroughSubject<ParallaxInterval<Double>?, Fault>()
        var failed = false
        let other = Just(2.0).parallax(whenAvailable: config.eraseToAnyPublisher())
            .sink(receiveCompletion: {
                if case .failure(.offline) = $0 { failed = true }
            }, receiveValue: { _ in XCTFail("No interval yet") })
        config.send(completion: .failure(.offline))
        XCTAssertTrue(failed)
        other.cancel()
    }
}

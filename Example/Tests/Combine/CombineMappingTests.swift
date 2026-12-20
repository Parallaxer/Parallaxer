import XCTest
import Combine
import Parallaxer
import ParallaxerCombine

private final class DemandProbe<Input>: Subscriber {
    typealias Failure = Never
    var values = [Input]()
    var subscription: Subscription?
    var finished = false
    func receive(subscription: Subscription) { self.subscription = subscription }
    func receive(_ value: Input) -> Subscribers.Demand {
        values.append(value)
        return .none
    }
    func receive(completion: Subscribers.Completion<Never>) { finished = true }
}

final class CombineMappingTests: XCTestCase {
    private enum Fault: Error { case input, bounds }

    private func synchronousValues<P: Publisher>(_ stream: P) -> [P.Output] where P.Failure == Never {
        var values = [P.Output]()
        let token = stream.sink { values.append($0) }
        token.cancel()
        return values
    }

    func testFixedDemand() throws {
        let unit = ParallaxInterval<Double>.unit
        let out = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 100))
        let middle = try XCTUnwrap(ParallaxInterval<Double>(from: 0.25, to: 0.75))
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
        let probe = DemandProbe<Double>()
        mapped.subscribe(probe)
        let expected = [0.0, 50, 50, 100]
        XCTAssertTrue(probe.values.isEmpty)
        for count in 1...4 {
            probe.subscription?.request(.max(1))
            XCTAssertEqual(probe.values, Array(expected.prefix(count)))
        }
        probe.subscription?.request(.max(1))
        XCTAssertTrue(probe.finished)

        let early = DemandProbe<Double>()
        mapped.subscribe(early)
        early.subscription?.request(.max(1))
        XCTAssertFalse(cancelled)
        early.subscription?.cancel()
        XCTAssertTrue(cancelled)
        XCTAssertEqual(early.values, [0])
        XCTAssertFalse(early.finished)
    }

    func testFixedTypesAndErrors() throws {
        let unit = ParallaxInterval<CGFloat>.unit
        let line = try XCTUnwrap(ParallaxInterval(from: CGPoint.zero, to: CGPoint(x: 4, y: 8)))
        let percent = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 100))
        let source = PassthroughSubject<CGFloat, Fault>()
        let root = source.parallax(over: unit)
        var values = [Double]()
        let live = root.parallaxRelate(to: percent).parallaxValue()
            .sink(receiveCompletion: { _ in }, receiveValue: { values.append($0) })
        let output: AnyPublisher<CGPoint, Fault> = root.parallaxRelate(to: line).parallaxValue()
        var points = [CGPoint]()
        var failed = false
        let token = output.sink(receiveCompletion: {
            if case .failure(.input) = $0 { failed = true }
        }, receiveValue: { points.append($0) })
        source.send(0.25)
        source.send(0.5)
        source.send(completion: .failure(.input))
        XCTAssertEqual(values, [25, 50])
        XCTAssertEqual(points, [CGPoint(x: 1, y: 2), CGPoint(x: 2, y: 4)])
        XCTAssertTrue(failed)
        live.cancel()
        token.cancel()
    }
}

extension CombineMappingTests {
    func testRecoversAfterEqualEndpoints() {
        let input = PassthroughSubject<Double, Never>()
        let ends = PassthroughSubject<Double, Never>()
        let bounds = ends.map { ParallaxInterval(from: 0.0, to: $0) }
        var values = [Double?]()
        var inputCancelled = false
        var boundsCancelled = false
        let token = input.handleEvents(receiveCancel: { inputCancelled = true })
            .parallax(whenAvailable: bounds.handleEvents(receiveCancel: { boundsCancelled = true }))
            .sink { values.append($0?.position) }
        input.send(20)
        [100.0, 0, 200].forEach(ends.send)
        XCTAssertEqual(values, [0.2, nil, 0.1])

        ends.send(0)
        token.cancel()
        XCTAssertTrue(inputCancelled)
        XCTAssertTrue(boundsCancelled)
        ends.send(100)
        XCTAssertEqual(values, [0.2, nil, 0.1, nil])
    }

    func testReversedAndChangingBounds() throws {
        let reversed = try XCTUnwrap(ParallaxInterval<Double>(from: 10, to: 0))
        var finished = false
        let fixed = [10.0, 0].publisher.parallax(over: Just(reversed))
            .handleEvents(receiveCompletion: { _ in finished = true })
        XCTAssertEqual(synchronousValues(fixed.map(\.position)), [0, 1])
        XCTAssertTrue(finished)

        let start = PassthroughSubject<Double, Never>()
        let end = PassthroughSubject<Double, Never>()
        let changing = start.combineLatest(end) { ParallaxInterval(from: $0, to: $1) }
        var positions = [Double?]()
        let live = Just(12.5).parallax(whenAvailable: changing)
            .sink { positions.append($0?.position) }
        start.send(10)
        XCTAssertTrue(positions.isEmpty)
        end.send(20)
        start.send(15)
        end.send(5)
        XCTAssertEqual(positions, [0.25, -0.5, 0.25])
        live.cancel()
    }
}

extension CombineMappingTests {
    func testSynchronousSettings() throws {
        let unit = ParallaxInterval<Double>.unit
        let out = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 100))
        let middle = try XCTUnwrap(ParallaxInterval<Double>(from: 0.25, to: 0.75))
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

        let large = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 200))
        let changing = [0.1, 0.5].publisher.parallax(over: settings)
            .parallaxRelate(to: [out, large].publisher.eraseToAnyPublisher())
        XCTAssertEqual(synchronousValues(changing.parallaxValue()), [20, 100])
    }

    func testLiveAndDelayed() throws {
        let unit = ParallaxInterval<Double>.unit
        let out = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 100))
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
        config.send(try XCTUnwrap(ParallaxInterval(from: 0, to: 200)))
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

    func testAvailability() {
        let input = PassthroughSubject<Double, Fault>()
        let ranges = PassthroughSubject<ParallaxInterval<Double>?, Fault>()
        var values = [Double?]()
        var completion: Subscribers.Completion<Fault>?
        let token = input.parallax(whenAvailable: ranges.eraseToAnyPublisher())
            .sink(receiveCompletion: { completion = $0 }, receiveValue: { values.append($0?.position) })
        input.send(10)
        input.send(20)
        XCTAssertTrue(values.isEmpty)
        ranges.send(ParallaxInterval(from: 0, to: 100))
        ranges.send(ParallaxInterval(from: 0, to: 0))
        input.send(50)
        input.send(50)
        ranges.send(ParallaxInterval(from: 0, to: 200))
        ranges.send(ParallaxInterval(from: 50, to: 0))
        XCTAssertEqual(values, [0.2, nil, nil, nil, 0.25, 0])
        XCTAssertNil(completion)
        ranges.send(completion: .failure(.bounds))
        XCTAssertEqual(completion, .failure(.bounds))
        token.cancel()
    }

    func testCompletedSettings() throws {
        let replay = [20.0, 50].publisher
        let interval = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 100))
        let valid = replay.parallax(whenAvailable: Just(Optional(interval)))
        let missing = replay.parallax(whenAvailable: Just(nil))
        let empty = replay.parallax(whenAvailable: Empty<ParallaxInterval<Double>?, Never>())
        XCTAssertEqual(synchronousValues(valid.map { $0?.position }), [0.2, 0.5])
        XCTAssertEqual(synchronousValues(missing.map { $0?.position }), [nil, nil])
        XCTAssertTrue(synchronousValues(empty).isEmpty)
    }

    func testOptionalDestinationRecovery() {
        let input = PassthroughSubject<Double, Never>()
        let destination = PassthroughSubject<ParallaxInterval<Double>?, Never>()
        let transforms = input.parallax(whenAvailable: Just(.unit))
        var values = [Double?]()
        let token = destination.combineLatest(transforms) { bounds, transform in
            bounds.flatMap { transform?.relate(to: $0).parallaxValue() }
        }.sink { values.append($0) }
        destination.send(ParallaxInterval(from: 0, to: 100))
        input.send(0.5)
        destination.send(nil)
        input.send(0.125)
        destination.send(ParallaxInterval(from: 0, to: 200))
        XCTAssertEqual(values, [50, nil, nil, 25])
        token.cancel()
    }
}

extension CombineMappingTests {
    func testMixedFailureTypes() throws {
        let unit = Just(ParallaxInterval<Double>.unit)
        let settings = unit.setFailureType(to: Fault.self).eraseToAnyPublisher()
        let out = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 100))
        let chain: AnyPublisher<Double, Fault> = [0.0, 0.5, 1].publisher
            .parallax(over: settings)
            .parallaxFocus(on: settings)
            .parallaxMorph(with: Just(.clampToUnitInterval).eraseToAnyPublisher())
            .parallaxRelate(to: Just(out).setFailureType(to: Fault.self).eraseToAnyPublisher())
            .parallaxValue()
        var output = [Double]()
        var completion: Subscribers.Completion<Fault>?
        let token = chain.sink(receiveCompletion: { completion = $0 },
                               receiveValue: { output.append($0) })
        XCTAssertEqual(output, [0, 50, 100])
        XCTAssertEqual(completion, .finished)
        token.cancel()
    }

    func testOptionalBoundsFailureWithInfallibleInput() {
        let config = PassthroughSubject<ParallaxInterval<Double>?, Fault>()
        var completion: Subscribers.Completion<Fault>?
        let token = Just(2.0).parallax(whenAvailable: config.eraseToAnyPublisher())
            .sink(receiveCompletion: { completion = $0 },
                  receiveValue: { _ in XCTFail("No interval yet") })
        config.send(completion: .failure(.bounds))
        XCTAssertEqual(completion, .failure(.bounds))
        token.cancel()
    }

    func testInputFailureWithInfallibleBoundsDuringGap() {
        let input = PassthroughSubject<Double, Fault>()
        let config = PassthroughSubject<ParallaxInterval<Double>?, Never>()
        var values = [Double?]()
        var completion: Subscribers.Completion<Fault>?
        let token = input.parallax(whenAvailable: config)
            .sink(receiveCompletion: { completion = $0 }, receiveValue: { values.append($0?.position) })
        config.send(nil)
        XCTAssertTrue(values.isEmpty)
        input.send(20)
        config.send(ParallaxInterval(from: 0, to: 100))
        config.send(nil)
        XCTAssertEqual(values, [nil, 0.2, nil])
        input.send(completion: .failure(.input))
        XCTAssertEqual(completion, .failure(.input))
        token.cancel()
    }
}

extension CombineMappingTests {
    func testAvailabilityRespectsOneRequestAtATime() throws {
        let inputs = PassthroughSubject<Double, Never>()
        let ranges = PassthroughSubject<ParallaxInterval<Double>?, Never>()
        let probe = DemandProbe<Double?>()
        inputs.parallax(whenAvailable: ranges).map { $0?.position }.subscribe(probe)
        let subscription = try XCTUnwrap(probe.subscription)
        defer { subscription.cancel() }

        subscription.request(.max(1))
        ranges.send(.unit)
        inputs.send(0.25)
        XCTAssertEqual(probe.values, [0.25])
        // A hot subject can drop a change without demand. Send the gap again with demand.
        ranges.send(nil)
        XCTAssertEqual(probe.values, [0.25])
        subscription.request(.max(1))
        ranges.send(nil)
        XCTAssertEqual(probe.values, [0.25, nil])
        subscription.request(.max(1))
        inputs.send(0.5)
        subscription.request(.max(1))
        ranges.send(.unit)
        XCTAssertEqual(probe.values, [0.25, nil, nil, 0.5])
        inputs.send(completion: .finished)
        XCTAssertFalse(probe.finished)
        ranges.send(completion: .finished)
        XCTAssertTrue(probe.finished)
    }

    func testFallibleInputKeepsItsErrorThroughInfallibleLiveSettings() throws {
        let inputs = PassthroughSubject<Double, Fault>()
        let focuses = PassthroughSubject<ParallaxInterval<Double>, Never>()
        let curves = PassthroughSubject<PositionCurve, Never>()
        let lines = PassthroughSubject<ParallaxInterval<CGPoint>, Never>()
        let output: AnyPublisher<CGPoint, Fault> = inputs
            .parallax(over: Just(.unit))
            .parallaxFocus(on: focuses)
            .parallaxMorph(with: curves)
            .parallaxRelate(to: lines)
            .parallaxValue()
        var points = [CGPoint]()
        var completion: Subscribers.Completion<Fault>?
        let token = output.sink(receiveCompletion: { completion = $0 }, receiveValue: { points.append($0) })
        defer { token.cancel() }
        inputs.send(0.25)
        focuses.send(.unit)
        curves.send(.reverse)
        XCTAssertTrue(points.isEmpty)
        lines.send(try XCTUnwrap(ParallaxInterval(from: .zero, to: CGPoint(x: 8, y: 4))))
        focuses.send(try XCTUnwrap(ParallaxInterval(from: 1, to: 0)))
        curves.send(.clampToUnitInterval)
        inputs.send(completion: .failure(.input))
        curves.send(.reverse)
        XCTAssertEqual(points, [CGPoint(x: 6, y: 3), CGPoint(x: 2, y: 1), CGPoint(x: 6, y: 3)])
        XCTAssertEqual(completion, .failure(.input))
    }

    func testEachFallibleSettingCanTerminateAnInfallibleTransform() {
        let root = Just(0.25).parallax(over: .unit)
        let ranges = PassthroughSubject<ParallaxInterval<Double>, Fault>()
        let curves = PassthroughSubject<PositionCurve, Fault>()
        let streams: [AnyPublisher<ParallaxTransform<Double>, Fault>] = [
            root.parallaxFocus(on: ranges.eraseToAnyPublisher()),
            root.parallaxRelate(to: ranges.eraseToAnyPublisher()),
            root.parallaxMorph(with: curves.eraseToAnyPublisher())
        ]
        var values = [[Double]](repeating: [], count: streams.count)
        var failures = [Fault]()
        let tokens = streams.enumerated().map { index, stream in
            stream.sink(receiveCompletion: {
                guard case .failure(let fault) = $0 else { return XCTFail("Expected setting failure") }
                failures.append(fault)
            }, receiveValue: { values[index].append($0.position) })
        }
        defer { tokens.forEach { $0.cancel() } }
        ranges.send(.unit)
        curves.send(.reverse)
        ranges.send(completion: .failure(.bounds))
        curves.send(completion: .failure(.bounds))
        XCTAssertEqual(values, [[0.25], [0.25], [0.75]])
        XCTAssertEqual(failures, [.bounds, .bounds, .bounds])
    }
}

extension CombineMappingTests {
    func testLateSubscriberStartsWithoutAnotherSubscribersCachedInput() {
        let input = PassthroughSubject<Double, Never>()
        let ranges = CurrentValueSubject<ParallaxInterval<Double>?, Never>(.unit)
        let stream = input.parallax(whenAvailable: ranges)
        var first = [Double?]()
        var second = [Double?]()
        let a = stream.sink { first.append($0?.position) }
        input.send(0.5)
        ranges.send(nil)
        let b = stream.sink { second.append($0?.position) }
        ranges.send(.unit)
        XCTAssertEqual(first, [0.5, nil, 0.5])
        XCTAssertTrue(second.isEmpty)
        a.cancel()
        ranges.send(nil)
        input.send(0.75)
        ranges.send(.unit)
        XCTAssertEqual(first, [0.5, nil, 0.5])
        XCTAssertEqual(second, [nil, 0.75])
        b.cancel()
    }
}

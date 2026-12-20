#if SWIFT_PACKAGE
import ParallaxerRxSwift
#endif
import Parallaxer
import RxBlocking
import RxSwift
import XCTest

final class RxParallaxTransformTests: XCTestCase {
    private enum Fault: Error { case input, bounds }

    func testNoTransform() throws {
        let bounds = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 10))
        let input: [Double] = [
            0, 2, 4, 6, 8, 10
        ]

        let parallax = Observable.from(input)
            .parallax(over: .just(bounds))
            .parallaxValue()

        // The output should be identical to the input.
        let expectedOutput = input

        XCTAssertEqual(try parallax.toBlocking().toArray(), expectedOutput)
    }

    func testUnclampedPosition() throws {
        let bounds = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 4))
        let destination = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 100))
        let input: [Double] = [
            5, 3, -1
        ]

        let parallax = Observable.from(input)
            .parallax(over: .just(bounds))
            .parallaxRelate(to: .just(destination))
            .parallaxValue()

        let expectedOutput: [Double] = [
            125, // 25 higher than hi bound.
            75,
            -25  // 25 lower than lo bound.
        ]

        XCTAssertEqual(try parallax.toBlocking().toArray(), expectedOutput)
    }

    func testClampedPosition() throws {
        let bounds = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 4))
        let destination = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 100))
        let input: [Double] = [
            5, 3, -1
        ]

        let parallax = Observable.from(input)
            .parallax(over: .just(bounds))
            .parallaxMorph(with: .just(.clampToUnitInterval))
            .parallaxRelate(to: .just(destination))
            .parallaxValue()

        let expectedOutput: [Double] = [
            100, 75, 0
        ]

        XCTAssertEqual(try parallax.toBlocking().toArray(), expectedOutput)
    }

    func testUnclampedOverSubinterval() throws {
        let bounds = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 4))
        let focus = try XCTUnwrap(ParallaxInterval<Double>(from: 2, to: 4))
        let destination = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 100))
        let input: [Double] = [
            1, 2, 3, 4, 5
        ]

        let parallax = Observable.from(input)
            .parallax(over: .just(bounds))
            .parallaxFocus(on: .just(focus))
            .parallaxRelate(to: .just(destination))
            .parallaxValue()

        let expectedOutput: [Double] = [
            -50, 0, 50, 100, 150
        ]

        XCTAssertEqual(try parallax.toBlocking().toArray(), expectedOutput)
    }

    func testClampedOverSubinterval() throws {
        let bounds = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 4))
        let focus = try XCTUnwrap(ParallaxInterval<Double>(from: 2, to: 4))
        let destination = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 100))
        let input: [Double] = [
            1, 2, 3, 4, 5
        ]

        let parallax = Observable.from(input)
            .parallax(over: .just(bounds))
            .parallaxFocus(on: .just(focus))
            .parallaxMorph(with: .just(.clampToUnitInterval))
            .parallaxRelate(to: .just(destination))
            .parallaxValue()

        let expectedOutput: [Double] = [
            0, 0, 50, 100, 100
        ]

        XCTAssertEqual(try parallax.toBlocking().toArray(), expectedOutput)
    }

    func testDifferentlyTypedTransforms() throws {
        let bounds = try XCTUnwrap(ParallaxInterval(from: CGPoint(x: 2, y: 2), to: CGPoint(x: 4, y: 4)))
        let destination = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 100))
        let input: [CGPoint] = [
            CGPoint(x: 2, y: 2),
            CGPoint(x: 3, y: 3),
            CGPoint(x: 4, y: 4)
        ]

        let pointTransform = Observable.from(input)
            .parallax(over: .just(bounds))

        let doubleTransform = pointTransform
            .parallaxRelate(to: .just(destination))

        let parallax = doubleTransform
            .parallaxValue()
            .map(round)

        let expectedOutput: [Double] = [
            0, 50, 100
        ]

        XCTAssertEqual(try parallax.toBlocking().toArray(), expectedOutput)
    }
}

extension RxParallaxTransformTests {
    func testRecoversAfterEqualEndpoints() {
        let input = PublishSubject<Double>()
        let ends = PublishSubject<Double>()
        let bounds = ends.map { ParallaxInterval(from: 0.0, to: $0) }
        var values = [Double?]()
        let token = input.parallax(whenAvailable: bounds)
            .subscribe(onNext: { values.append($0?.position) },
                       onError: { XCTFail("Unexpected error \($0)") })
        input.onNext(20)
        [100.0, 0, 200].forEach(ends.onNext)
        XCTAssertEqual(values, [0.2, nil, 0.1])

        ends.onNext(0)
        token.dispose()
        XCTAssertFalse(input.hasObservers)
        XCTAssertFalse(ends.hasObservers)
        ends.onNext(100)
        XCTAssertEqual(values, [0.2, nil, 0.1, nil])
    }
}

extension RxParallaxTransformTests {

    // MARK: Source examples

    func testRelateExample() throws {
        let bounds = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 3))
        let destination = try XCTUnwrap(ParallaxInterval<CGFloat>(from: 0, to: 6))
        let receiver = Observable<Double>.just(3)
            .parallax(over: .just(bounds))

        let result = receiver
            .parallaxRelate(to: .just(destination))
            .parallaxValue()

        XCTAssertEqual(try result.toBlocking().first(), 6)
    }

    func testMorphExample() throws {
        let bounds = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 3))
        let receiver = Observable<Double>.just(4)
            .parallax(over: .just(bounds))

        let result = receiver
            .parallaxMorph(with: .just(.clampToUnitInterval))
            .parallaxValue()

        XCTAssertEqual(try result.toBlocking().first(), 3)
    }

    func testFocusExample() throws {
        let bounds = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 4))
        let focus = try XCTUnwrap(ParallaxInterval<Double>(from: 2, to: 4))
        let receiver = Observable<Double>.just(1)
            .parallax(over: .just(bounds))

        let result = receiver
            .parallaxFocus(on: .just(focus))
            .do(onNext: { XCTAssertEqual($0.position, -0.5) })
            .parallaxValue()

        XCTAssertEqual(try result.toBlocking().first(), 1)
    }
}

extension RxParallaxTransformTests {
    
    // MARK: Readme examples

    func testPercentageReadmeExample() throws {
        let bounds = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 4))
        let destination = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 100))
        let input: [Double] = [
            0, 1, 2, 3, 4
        ]

        let root = Observable.from(input)
            .parallax(over: .just(bounds))

        let percentage = root
            .parallaxRelate(to: .just(destination))
            .parallaxValue()

        let expectedOutput: [Double] = [
            0, 25, 50, 75, 100
        ]

        XCTAssertEqual(try percentage.toBlocking().toArray(), expectedOutput)
    }
}

extension RxParallaxTransformTests {
    func testImmediateConfiguration() throws {
        let destination = try XCTUnwrap(ParallaxInterval<Double>(from: 0.0, to: 100))
        let replay = ReplaySubject<Double>.create(bufferSize: 3)
        [0.0, 0.5, 1].forEach(replay.onNext)
        let root = replay.parallax(over: .just(.unit))
        var outputs = [[Double]](repeating: [], count: 4)
        let streams: [Observable<Double>] = [
            root.parallaxValue(),
            root.parallaxRelate(to: .just(destination)).parallaxValue(),
            root.parallaxMorph(with: .just(.clampToUnitInterval)).parallaxValue(),
            root.parallaxFocus(on: .just(.unit)).parallaxValue()
        ]
        let tokens = streams.enumerated().map { i, stream in
            stream.subscribe(onNext: { outputs[i].append($0) })
        }
        defer { tokens.forEach { $0.dispose() } }
        replay.onNext(0.25)
        let expected = [0.0, 0.5, 1, 0.25]
        XCTAssertEqual(outputs, [expected, [0, 50, 100, 25], expected, expected])

        let cold = Observable<Double>.create { observer in
            [0.0, 0.5, 1].forEach(observer.onNext)
            observer.onCompleted()
            return Disposables.create()
        }
        let chain = cold.parallax(over: .just(.unit))
            .parallaxFocus(on: .just(.unit))
            .parallaxMorph(with: .just(.clampToUnitInterval))
            .parallaxRelate(to: .just(destination)).parallaxValue()
        XCTAssertEqual(try chain.toBlocking(timeout: 1).toArray(), [0, 50, 100])
    }

    func testChangingDestination() throws {
        let a = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 100))
        let b = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 200))
        let source = ReplaySubject<Double>.create(bufferSize: 2)
        let config = ReplaySubject<ParallaxInterval<Double>>.create(bufferSize: 2)
        let mapped = source.parallax(over: .just(.unit))
            .parallaxRelate(to: config.asObservable()).parallaxValue()
        var values = [Double]()
        let first = mapped.subscribe(onNext: { values.append($0) })
        source.onNext(0.1)
        source.onNext(0.5)
        XCTAssertTrue(values.isEmpty)
        config.onNext(a)
        config.onNext(b)
        XCTAssertEqual(values, [50, 100])
        first.dispose()
        values.removeAll()
        let second = mapped.subscribe(onNext: { values.append($0) })
        XCTAssertEqual(values, [20, 100])
        config.onCompleted()
        source.onNext(0.25)
        second.dispose()
        source.onNext(0.9)
        XCTAssertEqual(values, [20, 100, 50])
    }
}

extension RxParallaxTransformTests {
    func testFixedRxMapping() throws {
        let unit = ParallaxInterval<Double>.unit
        let percent = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 100))
        let input = [0.0, 0.5, 1]
        let root = Observable.from(input).parallax(over: unit)
        let focused = root.parallaxFocus(on: unit)
        let clamped = root.parallaxMorph(with: .clampToUnitInterval)
        let related = root.parallaxRelate(to: percent)
        for stream in [root, focused, clamped] {
            XCTAssertEqual(try stream.parallaxValue().toBlocking(timeout: 1).toArray(), input)
        }
        XCTAssertEqual(try related.parallaxValue().toBlocking(timeout: 1).toArray(), [0, 50, 100])

        let middle = try XCTUnwrap(ParallaxInterval<Double>(from: 0.25, to: 0.75))
        let positions = root.parallaxFocus(on: middle).map { $0.position }
        XCTAssertEqual(try positions.toBlocking(timeout: 1).toArray(), [-0.5, 0.5, 1.5])

        let replay = ReplaySubject<Double>.create(bufferSize: 3)
        input.forEach(replay.onNext)
        var outputs = [Double]()
        let token = replay.parallax(over: unit).parallaxFocus(on: unit)
            .parallaxMorph(with: .clampToUnitInterval)
            .parallaxRelate(to: percent).parallaxValue()
            .subscribe(onNext: { outputs.append($0) })
        defer { token.dispose() }
        XCTAssertEqual(outputs, [0, 50, 100])
        replay.onNext(0.25)
        XCTAssertEqual(outputs, [0, 50, 100, 25])

        let line = try XCTUnwrap(ParallaxInterval(from: CGPoint.zero, to: CGPoint(x: 2, y: 4)))
        let values = Observable.from([-1.0, 0.5, 0.5, 2.0])
            .parallax(over: unit).parallaxFocus(on: unit)
            .parallaxMorph(with: .clampToUnitInterval)
            .parallaxRelate(to: line).parallaxValue()
        let mid = CGPoint(x: 1, y: 2)
        XCTAssertEqual(try values.toBlocking(timeout: 1).toArray(),
                       [.zero, mid, mid, line.to])
        let failure = Observable<Double>.error(Fault.input)
        XCTAssertThrowsError(try failure.parallax(over: unit).toBlocking(timeout: 1).first()) {
            XCTAssertEqual($0 as? Fault, .input)
        }
    }
}

extension RxParallaxTransformTests {
    func testIntervalAvailability() {
        let input = PublishSubject<Double>()
        let ranges = PublishSubject<ParallaxInterval<Double>?>()
        var values = [Double?]()
        var error: Error?
        let token = input.parallax(whenAvailable: ranges.asObservable())
            .subscribe(onNext: { values.append($0?.position) }, onError: { error = $0 })
        defer { token.dispose() }
        input.onNext(10)
        input.onNext(20)
        XCTAssertTrue(values.isEmpty)
        ranges.onNext(ParallaxInterval(from: 0, to: 100))
        ranges.onNext(ParallaxInterval(from: 0, to: 0))
        input.onNext(50)
        input.onNext(50)
        ranges.onNext(ParallaxInterval(from: 0, to: 200))
        ranges.onNext(ParallaxInterval(from: 50, to: 0))
        XCTAssertEqual(values, [0.2, nil, nil, nil, 0.25, 0])
        XCTAssertNil(error)
        ranges.onError(Fault.bounds)
        XCTAssertEqual(error as? Fault, .bounds)
        XCTAssertFalse(input.hasObservers)
        XCTAssertFalse(ranges.hasObservers)
    }

    func testInputFailureDuringGap() {
        let input = PublishSubject<Double>()
        let ranges = PublishSubject<ParallaxInterval<Double>?>()
        var values = [Double?]()
        var error: Error?
        let token = input.parallax(whenAvailable: ranges.asObservable())
            .subscribe(onNext: { values.append($0?.position) }, onError: { error = $0 })
        defer { token.dispose() }
        ranges.onNext(nil)
        XCTAssertTrue(values.isEmpty)
        input.onNext(20)
        ranges.onNext(ParallaxInterval(from: 0, to: 100))
        ranges.onNext(nil)
        XCTAssertEqual(values, [nil, 0.2, nil])
        input.onError(Fault.input)
        XCTAssertEqual(error as? Fault, .input)
        XCTAssertFalse(ranges.hasObservers)
    }

    func testCompletedSettings() throws {
        let replay = ReplaySubject<Double>.create(bufferSize: 2)
        replay.onNext(20)
        replay.onNext(50)
        replay.onCompleted()
        func positions(_ bounds: Observable<ParallaxInterval<Double>?>) throws -> [Double?] {
            try replay.parallax(whenAvailable: bounds).map { $0?.position }
                .toBlocking(timeout: 1).toArray()
        }
        let interval = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: 100))
        XCTAssertEqual(try positions(.just(interval)), [0.2, 0.5])
        XCTAssertEqual(try positions(.just(nil)), [nil, nil])
        XCTAssertEqual(try positions(.empty()), [])
    }

    func testOptionalDestinationRecovery() {
        let input = PublishSubject<Double>()
        let destination = PublishSubject<ParallaxInterval<Double>?>()
        let transforms = input.parallax(whenAvailable: .just(.unit))
        var values = [Double?]()
        let token = Observable.combineLatest(destination, transforms) { bounds, transform in
            bounds.flatMap { transform?.relate(to: $0).parallaxValue() }
        }.subscribe(onNext: { values.append($0) })
        defer { token.dispose() }
        destination.onNext(ParallaxInterval(from: 0, to: 100))
        input.onNext(0.5)
        destination.onNext(nil)
        input.onNext(0.125)
        destination.onNext(ParallaxInterval(from: 0, to: 200))
        XCTAssertEqual(values, [50, nil, nil, 25])
    }
}

extension RxParallaxTransformTests {
    func testBothEndpointsRemainLiveAfterInputCompletes() {
        let starts = PublishSubject<Double>()
        let ends = PublishSubject<Double>()
        let intervals = Observable.combineLatest(starts, ends, resultSelector: ParallaxInterval<Double>.init)
        var positions = [Double?]()
        var completed = false
        let token = Observable.just(3.0).parallax(whenAvailable: intervals)
            .subscribe(onNext: { positions.append($0?.position) },
                       onError: { XCTFail("Unexpected error: \($0)") },
                       onCompleted: { completed = true })
        defer { token.dispose() }
        starts.onNext(0)
        XCTAssertTrue(positions.isEmpty)
        ends.onNext(12)
        starts.onNext(12)
        starts.onCompleted()
        XCTAssertFalse(completed)
        ends.onNext(12)
        ends.onNext(0)
        ends.onCompleted()
        XCTAssertEqual(positions, [0.25, nil, nil, 0.75])
        XCTAssertTrue(completed)
        XCTAssertFalse(ends.hasObservers)
    }

    func testLiveFocusAndCurveRecomputeAndDisposeOnSettingError() throws {
        let input = PublishSubject<Double>()
        let focus = PublishSubject<ParallaxInterval<Double>>()
        let curves = PublishSubject<PositionCurve>()
        var positions = [Double]()
        var failure: Fault?
        let token = input.parallax(over: .unit)
            .parallaxFocus(on: focus.asObservable())
            .parallaxMorph(with: curves.asObservable())
            .subscribe(onNext: { positions.append($0.position) }, onError: { failure = $0 as? Fault })
        defer { token.dispose() }
        input.onNext(0.5)
        input.onNext(0.25)
        curves.onNext(.reverse)
        XCTAssertTrue(positions.isEmpty)
        focus.onNext(.unit)
        focus.onNext(try XCTUnwrap(ParallaxInterval(from: 1, to: 0)))
        curves.onNext(.clampToUnitInterval)
        curves.onError(Fault.bounds)
        input.onNext(1)
        XCTAssertEqual(positions, [0.75, 0.25, 0.75])
        XCTAssertEqual(failure, .bounds)
        XCTAssertFalse(input.hasObservers)
        XCTAssertFalse(focus.hasObservers)
        XCTAssertFalse(curves.hasObservers)
    }
}

extension RxParallaxTransformTests {
    func testLateSubscriberStartsWithoutAnotherSubscribersCachedInput() {
        let input = PublishSubject<Double>()
        let ranges = BehaviorSubject<ParallaxInterval<Double>?>(value: .unit)
        let stream = input.parallax(whenAvailable: ranges.asObservable())
        var first = [Double?]()
        var second = [Double?]()
        let a = stream.subscribe(onNext: { first.append($0?.position) })
        input.onNext(0.5)
        ranges.onNext(nil)
        let b = stream.subscribe(onNext: { second.append($0?.position) })
        ranges.onNext(.unit)
        XCTAssertEqual(first, [0.5, nil, 0.5])
        XCTAssertTrue(second.isEmpty)
        a.dispose()
        ranges.onNext(nil)
        input.onNext(0.75)
        ranges.onNext(.unit)
        XCTAssertEqual(first, [0.5, nil, 0.5])
        XCTAssertEqual(second, [nil, 0.75])
        b.dispose()
        XCTAssertFalse(input.hasObservers)
        XCTAssertFalse(ranges.hasObservers)
    }
}

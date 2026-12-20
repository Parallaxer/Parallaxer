#if SWIFT_PACKAGE
import ParallaxerRxSwift
#endif
import Parallaxer
import RxBlocking
import RxSwift
import XCTest

final class RxParallaxTransformTests: XCTestCase {

    func testNoTransform() {
        let input: [Double] = [
            0, 2, 4, 6, 8, 10
        ]

        let parallax = Observable.from(input)
            .parallax(over: .interval(from: 0, to: 10))
            .parallaxValue()

        // The output should be identical to the input.
        let expectedOutput = input

        XCTAssertEqual(try parallax.toBlocking().toArray(), expectedOutput)
    }

    func testUnclampedPosition() {
        let input: [Double] = [
            5, 3, -1
        ]

        let parallax = Observable.from(input)
            .parallax(over: .interval(from: 0, to: 4))
            .parallaxRelate(to: .interval(from: 0, to: 100))
            .parallaxValue()

        let expectedOutput: [Double] = [
            125, // 25 higher than hi bound.
            75,
            -25  // 25 lower than lo bound.
        ]

        XCTAssertEqual(try parallax.toBlocking().toArray(), expectedOutput)
    }

    func testClampedPosition() {
        let input: [Double] = [
            5, 3, -1
        ]

        let parallax = Observable.from(input)
            .parallax(over: .interval(from: 0, to: 4))
            .parallaxMorph(with: .just(.clampToUnitInterval))
            .parallaxRelate(to: .interval(from: 0, to: 100))
            .parallaxValue()

        let expectedOutput: [Double] = [
            100, 75, 0
        ]

        XCTAssertEqual(try parallax.toBlocking().toArray(), expectedOutput)
    }

    func testUnclampedOverSubinterval() {
        let input: [Double] = [
            1, 2, 3, 4, 5
        ]

        let parallax = Observable.from(input)
            .parallax(over: .interval(from: 0, to: 4))
            .parallaxFocus(on: .interval(from: 2, to: 4))
            .parallaxRelate(to: .interval(from: 0, to: 100))
            .parallaxValue()

        let expectedOutput: [Double] = [
            -50, 0, 50, 100, 150
        ]

        XCTAssertEqual(try parallax.toBlocking().toArray(), expectedOutput)
    }

    func testClampedOverSubinterval() {
        let input: [Double] = [
            1, 2, 3, 4, 5
        ]

        let parallax = Observable.from(input)
            .parallax(over: .interval(from: 0, to: 4))
            .parallaxFocus(on: .interval(from: 2, to: 4))
            .parallaxMorph(with: .just(.clampToUnitInterval))
            .parallaxRelate(to: .interval(from: 0, to: 100))
            .parallaxValue()

        let expectedOutput: [Double] = [
            0, 0, 50, 100, 100
        ]

        XCTAssertEqual(try parallax.toBlocking().toArray(), expectedOutput)
    }

    func testDifferentlyTypedTransforms() {
        let input: [CGPoint] = [
            CGPoint(x: 2, y: 2),
            CGPoint(x: 3, y: 3),
            CGPoint(x: 4, y: 4)
        ]

        let pointTransform = Observable.from(input)
            .parallax(over: .interval(from: CGPoint(x: 2, y: 2), to: CGPoint(x: 4, y: 4)))

        let doubleTransform = pointTransform
            .parallaxRelate(to: .interval(from: 0, to: 100))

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
    
    // MARK: Error cases
    
    func testZeroLengthIntervalError() {
        let input: [Double] = [
            0, 2, 4, 6, 8, 10
        ]

        let parallax = Observable.from(input)
            .parallax(over: .interval(from: 1, to: 1))
            .parallaxValue()

        XCTAssertThrowsError(try parallax.toBlocking().toArray())
    }
}

extension RxParallaxTransformTests {

    // MARK: Source examples

    func testRelateExample() {
        let receiver = Observable<Double>.just(3)
            .parallax(over: .interval(from: 0, to: 3))

        let result = receiver
            .parallaxRelate(to: ParallaxInterval<CGFloat>.rx.interval(from: 0, to: 6))
            .parallaxValue()

        XCTAssertEqual(try result.toBlocking().first(), 6)
    }

    func testMorphExample() {
        let receiver = Observable<Double>.just(4)
            .parallax(over: .interval(from: 0, to: 3))

        let result = receiver
            .parallaxMorph(with: .just(.clampToUnitInterval))
            .parallaxValue()

        XCTAssertEqual(try result.toBlocking().first(), 3)
    }

    func testFocusExample() {
        let receiver = Observable<Double>.just(1)
            .parallax(over: .interval(from: 0, to: 4))

        let result = receiver
            .parallaxFocus(on: .interval(from: 2, to: 4))
            .parallaxValue()

        XCTAssertEqual(try result.toBlocking().first(), 1)
    }
}

extension RxParallaxTransformTests {
    
    // MARK: Readme examples

    func testPercentageReadmeExample() {
        let input: [Double] = [
            0, 1, 2, 3, 4
        ]

        let root = Observable.from(input)
            .parallax(over: .interval(from: 0, to: 4))

        let percentage = root
            .parallaxRelate(to: .interval(from: 0, to: 100))
            .parallaxValue()

        let expectedOutput: [Double] = [
            0, 25, 50, 75, 100
        ]

        XCTAssertEqual(try percentage.toBlocking().toArray(), expectedOutput)
    }
}

extension RxParallaxTransformTests {
    func testImmediateConfiguration() throws {
        let replay = ReplaySubject<Double>.create(bufferSize: 3)
        [0.0, 0.5, 1].forEach(replay.onNext)
        let root = replay.parallax(over: .interval(from: 0, to: 1))
        var outputs = [[Double]](repeating: [], count: 4)
        let streams: [Observable<Double>] = [
            root.parallaxValue(),
            root.parallaxRelate(to: .interval(from: 0.0, to: 100)).parallaxValue(),
            root.parallaxMorph(with: .just(.clampToUnitInterval)).parallaxValue(),
            root.parallaxFocus(on: .interval(from: 0, to: 1)).parallaxValue()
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
        let chain = cold.parallax(over: .interval(from: 0, to: 1))
            .parallaxFocus(on: .interval(from: 0, to: 1))
            .parallaxMorph(with: .just(.clampToUnitInterval))
            .parallaxRelate(to: .interval(from: 0.0, to: 100)).parallaxValue()
        XCTAssertEqual(try chain.toBlocking(timeout: 1).toArray(), [0, 50, 100])
    }

    func testChangingDestination() throws {
        let a = try ParallaxInterval<Double>(from: 0, to: 100)
        let b = try ParallaxInterval<Double>(from: 0, to: 200)
        let source = ReplaySubject<Double>.create(bufferSize: 2)
        let config = ReplaySubject<ParallaxInterval<Double>>.create(bufferSize: 2)
        let mapped = source.parallax(over: .interval(from: 0, to: 1))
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
        let unit = try ParallaxInterval<Double>(from: 0, to: 1)
        let percent = try ParallaxInterval<Double>(from: 0, to: 100)
        let input = [0.0, 0.5, 1]
        let root = Observable.from(input).parallax(over: unit)
        let focused = root.parallaxFocus(on: unit)
        let clamped = root.parallaxMorph(with: .clampToUnitInterval)
        let related = root.parallaxRelate(to: percent)
        for stream in [root, focused, clamped] {
            XCTAssertEqual(try stream.parallaxValue().toBlocking(timeout: 1).toArray(), input)
        }
        XCTAssertEqual(try related.parallaxValue().toBlocking(timeout: 1).toArray(), [0, 50, 100])

        let middle = try ParallaxInterval<Double>(from: 0.25, to: 0.75)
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

        let line = try ParallaxInterval(from: CGPoint.zero, to: CGPoint(x: 2, y: 4))
        let values = Observable.from([-1.0, 0.5, 0.5, 2.0])
            .parallax(over: unit).parallaxFocus(on: unit)
            .parallaxMorph(with: .clampToUnitInterval)
            .parallaxRelate(to: line).parallaxValue()
        let mid = CGPoint(x: 1, y: 2)
        XCTAssertEqual(try values.toBlocking(timeout: 1).toArray(),
                       [.zero, mid, mid, line.to])
        let failure = Observable<Double>.error(ParallaxError.zeroLengthInterval)
        XCTAssertThrowsError(try failure.parallax(over: unit).toBlocking(timeout: 1).first()) {
            XCTAssertTrue($0 is ParallaxError)
        }
    }
}

extension RxParallaxTransformTests {
    func testIntervalAvailability() throws {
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
        ranges.onNext(try ParallaxInterval(from: 0, to: 100))
        ranges.onNext(nil)
        input.onNext(50)
        ranges.onNext(try ParallaxInterval(from: 0, to: 200))
        ranges.onNext(try ParallaxInterval(from: 50, to: 0))
        XCTAssertEqual(values, [nil, 0.2, nil, nil, 0.25, 0])
        XCTAssertNil(error)
        ranges.onError(ParallaxError.zeroLengthInterval)
        XCTAssertTrue(error is ParallaxError)
        XCTAssertFalse(input.hasObservers)
        XCTAssertFalse(ranges.hasObservers)

        let replay = ReplaySubject<Double>.create(bufferSize: 2)
        replay.onNext(20)
        replay.onNext(50)
        replay.onCompleted()
        let interval = try ParallaxInterval<Double>(from: 0, to: 100)
        let positions = replay.parallax(whenAvailable: .just(interval)).map { $0?.position }
        XCTAssertEqual(try positions.toBlocking(timeout: 1).toArray(), [0.2, 0.5])
    }
}

import XCTest
import Parallaxer
import ParallaxerRxSwift
import ParallaxerCombine
import RxSwift
import Combine

final class JointImportTests: XCTestCase {
    func testBothClients() {
        let a: Observable<Double> = Observable.just(0.5)
            .parallax(over: .unit).parallaxValue()
        let b: AnyPublisher<Double, Never> = Just(0.5)
            .parallax(over: .unit).parallaxValue()
        var outputs = [Double]()
        let rx = a.subscribe(onNext: { outputs.append($0) })
        let combine = b.sink { outputs.append($0) }
        XCTAssertEqual(outputs, [0.5, 0.5])
        rx.dispose()
        combine.cancel()
    }

    func testBothClientsPreserveMissingBounds() {
        let bounds = ParallaxInterval(from: 0.0, to: 0.0)
        let a: Observable<Double?> = Observable.just(0.5)
            .parallax(whenAvailable: .just(bounds)).map { $0?.position }
        let b: AnyPublisher<Double?, Never> = Just(0.5)
            .parallax(whenAvailable: Just(bounds)).map { $0?.position }.eraseToAnyPublisher()
        var outputs = [Double?]()
        let rx = a.subscribe(onNext: { outputs.append($0) })
        let combine = b.sink { outputs.append($0) }
        XCTAssertEqual(outputs, [nil, nil])
        rx.dispose()
        combine.cancel()
    }
}

extension JointImportTests {
    func testAdaptersAgreeForEveryOrderingOfInputsBoundsAndGaps() {
        // Every five-event sequence from two inputs, forward and reversed bounds, and a gap.
        // Use a scalar oracle independent of ParallaxTransform to catch shared mistakes.
        typealias Bounds = ParallaxInterval<Double>
        enum Event {
            case input(Double)
            case bounds(Double, Double)
        }
        let events: [Event] = [.input(0), .input(12), .bounds(0, 8), .bounds(8, 0), .bounds(0, 0)]
        let sequences = (0..<5).reduce([[Event]()]) { prefixes, _ in
            prefixes.flatMap { prefix in events.map { prefix + [$0] } }
        }
        XCTAssertEqual(sequences.count, 3_125)
        for sequence in sequences {
            let rxInputs = PublishSubject<Double>()
            let rxBounds = PublishSubject<Bounds?>()
            let inputs = PassthroughSubject<Double, Never>()
            let bounds = PassthroughSubject<Bounds?, Never>()
            var rxValues = [Double?]()
            var combineValues = [Double?]()
            let rx = rxInputs.parallax(whenAvailable: rxBounds.asObservable())
                .subscribe(onNext: { rxValues.append($0?.position) })
            let combine = inputs.parallax(whenAvailable: bounds)
                .sink { combineValues.append($0?.position) }
            defer {
                rx.dispose()
                combine.cancel()
            }

            var latestInput: Double?
            var latestBounds: (Double, Double)?
            var expected = [Double?]()
            for (index, event) in sequence.enumerated() {
                switch event {
                case .input(let input):
                    latestInput = input
                    rxInputs.onNext(input)
                    inputs.send(input)
                case .bounds(let start, let end):
                    latestBounds = (start, end)
                    let setting = Bounds(from: start, to: end)
                    rxBounds.onNext(setting)
                    bounds.send(setting)
                }
                if let input = latestInput, let (start, end) = latestBounds {
                    expected.append(start == end ? nil : (input - start) / (end - start))
                }
                guard rxValues == expected, combineValues == expected else {
                    XCTFail("After \(sequence.prefix(index + 1)), expected \(expected), "
                            + "got Rx \(rxValues), Combine \(combineValues)")
                    return
                }
            }
        }
    }
}

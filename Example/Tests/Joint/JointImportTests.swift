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

import XCTest
import Parallaxer
import ParallaxerRxSwift
import ParallaxerCombine
import RxSwift
import Combine

final class JointImportTests: XCTestCase {
    func testBothClients() {
        let a: Observable<Double> = Observable.just(0.5)
            .parallax(over: .interval(from: 0, to: 1)).parallaxValue()
        let b: AnyPublisher<Double, ParallaxError> = Just(0.5)
            .parallax(over: .interval(from: 0, to: 1)).parallaxValue()
        var outputs = [Double]()
        let rx = a.subscribe(onNext: { outputs.append($0) })
        let combine = b.sink(receiveCompletion: { _ in }, receiveValue: { outputs.append($0) })
        XCTAssertEqual(outputs, [0.5, 0.5])
        rx.dispose()
        combine.cancel()
    }
}

#if !DEBUG
import Combine
import Parallaxer
import ParallaxerCombine
import ParallaxerRxSwift
import RxSwift
import XCTest

final class MappingBenchmarkTests: XCTestCase {
    func testMatchingCosts() throws {
        let input = try XCTUnwrap(ParallaxInterval<CGFloat>(from: 0, to: 1000))
        let output = try XCTUnwrap(ParallaxInterval<CGFloat>(from: 0, to: -80))
        func convert(_ x: CGFloat) -> CGFloat {
            ParallaxTransform(interval: input, parallaxValue: x)
                .morph(with: .clampToUnitInterval).morph(with: .easeInOut)
                .relate(to: output).parallaxValue()
        }
        var count = 0
        var sum: CGFloat = 0
        func consume(_ x: CGFloat) {
            count += 1
            sum += x
        }
        var reference: CGFloat?
        func run(_ label: String, _ send: (CGFloat) -> Void) {
            var costs = [Double]()
            for pass in 0...5 {
                count = 0
                sum = 0
                let start = DispatchTime.now().uptimeNanoseconds
                for _ in 0..<100 {
                    for i in -50...1049 { send(CGFloat(i)) }
                }
                let elapsed = DispatchTime.now().uptimeNanoseconds - start
                XCTAssertEqual(count, 110_000)
                if let reference = reference {
                    XCTAssertEqual(sum, reference, accuracy: 1e-6)
                } else {
                    reference = sum
                }
                if pass > 0 { costs.append(Double(elapsed) / 110_000) }
            }
            print(label, costs.sorted()[2], "ns/sample", sum)
        }
        run("Base") { consume(convert($0)) }
        let rx = PublishSubject<CGFloat>()
        let rxPaths: [(String, Observable<CGFloat>)] = [
            ("Rx map", rx.map(convert)),
            ("Rx fixed", rx.parallax(over: input).parallaxMorph(with: .clampToUnitInterval)
                .parallaxMorph(with: .easeInOut).parallaxRelate(to: output).parallaxValue()),
            ("Rx dynamic", rx.parallax(over: .just(input))
                .parallaxMorph(with: .just(.clampToUnitInterval))
                .parallaxMorph(with: .just(.easeInOut))
                .parallaxRelate(to: .just(output)).parallaxValue())
        ]
        for (label, stream) in rxPaths {
            let token = stream.subscribe(onNext: consume)
            run(label, rx.onNext)
            token.dispose()
        }
        let cb = PassthroughSubject<CGFloat, Never>()
        let cbPaths: [(String, AnyPublisher<CGFloat, Never>)] = [
            ("Combine map", cb.map(convert).eraseToAnyPublisher()),
            ("Combine fixed", cb.parallax(over: input).parallaxMorph(with: .clampToUnitInterval)
                .parallaxMorph(with: .easeInOut).parallaxRelate(to: output).parallaxValue()),
            ("Combine dynamic", cb.parallax(over: Just(input).eraseToAnyPublisher())
                .parallaxMorph(with: Just(PositionCurve.clampToUnitInterval).eraseToAnyPublisher())
                .parallaxMorph(with: Just(PositionCurve.easeInOut).eraseToAnyPublisher())
                .parallaxRelate(to: Just(output).eraseToAnyPublisher()).parallaxValue())
        ]
        for (label, stream) in cbPaths {
            let token = stream.sink(receiveValue: consume)
            run(label, cb.send)
            token.cancel()
        }
    }
}
#endif

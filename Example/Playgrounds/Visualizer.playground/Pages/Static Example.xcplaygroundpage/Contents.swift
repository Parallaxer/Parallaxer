import Parallaxer
import PlaygroundSupport
import RxSwift
import UIKit

PlaygroundPage.current.needsIndefiniteExecution = true
DispatchQueue.main.async {
    let visualizer = ParallaxView(frame: CGRect(x: 0, y: 0, width: 600, height: 600))

    if let source = ParallaxInterval(from: 0.0, to: 10),
       let destination = ParallaxInterval(from: -5.0, to: 15) {
        Observable.just(7.0)
            .parallax(over: source, visualizer: visualizer)
            .parallaxRelate(to: destination, visualizer: visualizer)
            .parallaxFocus(on: source, visualizer: visualizer)
            .parallaxMorph(with: .clampToUnitInterval, visualizer: visualizer)
            .parallaxMorph(with: .oscillate(numberOfTimes: 3), visualizer: visualizer)
            .subscribe()
            .disposed(by: visualizer.disposeBag)
    }

    PlaygroundPage.current.liveView = visualizer
}

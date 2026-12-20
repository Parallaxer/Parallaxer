import Parallaxer
import PlaygroundSupport
import RxSwift
import UIKit

PlaygroundPage.current.needsIndefiniteExecution = true
DispatchQueue.main.async {
    let view = InteractiveParallaxView(frame: CGRect(x: 0, y: 0, width: 500, height: 600))
    let visualizer = view.visualizer

    if let source = ParallaxInterval(from: view.slider.minimumValue, to: view.slider.maximumValue),
       let destination = ParallaxInterval(from: -5.0, to: 15),
       let focus = ParallaxInterval(from: 0.0, to: 10) {
        view.sliderValues
            .parallax(over: source, visualizer: visualizer)
            .parallaxRelate(to: destination, visualizer: visualizer)
            .parallaxFocus(on: focus, visualizer: visualizer)
            .parallaxMorph(with: .clampToUnitInterval, visualizer: visualizer)
            .parallaxMorph(with: .oscillate(numberOfTimes: 3), visualizer: visualizer)
            .subscribe()
            .disposed(by: visualizer.disposeBag)
    }

    PlaygroundPage.current.liveView = view
}

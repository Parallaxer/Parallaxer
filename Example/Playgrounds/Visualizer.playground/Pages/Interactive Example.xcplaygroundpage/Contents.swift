import PlaygroundSupport
import UIKit

PlaygroundPage.current.needsIndefiniteExecution = true
DispatchQueue.main.async {
    PlaygroundPage.current.liveView = InteractiveParallaxView.makeExample(
        frame: CGRect(x: 0, y: 0, width: 500, height: 600)
    )
}

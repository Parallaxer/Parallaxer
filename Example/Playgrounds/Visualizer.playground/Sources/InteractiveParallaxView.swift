import Parallaxer
import RxSwift
import UIKit

public final class InteractiveParallaxView: UIView {
    public let slider: UISlider = {
        let slider = UISlider()
        slider.translatesAutoresizingMaskIntoConstraints = false
        slider.isContinuous = true
        slider.minimumValue = 0
        slider.maximumValue = 100
        slider.accessibilityLabel = "Input"
        slider.thumbTintColor = UIColor(red: 32/255, green: 203/255, blue: 204/255, alpha: 1)
        slider.minimumTrackTintColor = slider.thumbTintColor
        slider.maximumTrackTintColor = .darkGray
        return slider
    }()

    public let visualizer: ParallaxView = {
        let visualizer = ParallaxView()
        visualizer.translatesAutoresizingMaskIntoConstraints = false
        return visualizer
    }()

    private let values = PublishSubject<Float>()

    /// The app and interactive playground share one slider-driven chain.
    public static func makeExample(frame: CGRect = .zero) -> InteractiveParallaxView {
        let view = InteractiveParallaxView(frame: frame)
        view.slider.value = 35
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
        return view
    }

    /// Read the current slider value at subscription, then forward every change.
    public var sliderValues: Observable<Float> {
        Observable.deferred { [weak self] in
            guard let self = self else { return .empty() }
            return self.values.startWith(self.slider.value)
        }
        .subscribeOn(ConcurrentMainScheduler.instance)
    }

    @objc private func valueChanged() {
        values.onNext(slider.value)
    }

    public override init(frame: CGRect) {
        super.init(frame: frame)

        backgroundColor = visualizer.backgroundColor

        addSubview(slider)
        slider.addTarget(self, action: #selector(valueChanged), for: .valueChanged)
        slider.heightAnchor.constraint(equalToConstant: 44).isActive = true
        slider.topAnchor.constraint(equalTo: topAnchor).isActive = true
        slider.leadingAnchor.constraint(equalTo: leadingAnchor).isActive = true
        slider.trailingAnchor.constraint(equalTo: trailingAnchor).isActive = true

        addSubview(visualizer)
        visualizer.topAnchor.constraint(equalTo: slider.bottomAnchor, constant: 20).isActive = true
        visualizer.leadingAnchor.constraint(equalTo: leadingAnchor).isActive = true
        visualizer.trailingAnchor.constraint(equalTo: trailingAnchor).isActive = true
        visualizer.bottomAnchor.constraint(equalTo: bottomAnchor).isActive = true
    }

    /// The playground constructs this view programmatically.
    required init?(coder: NSCoder) {
        return nil
    }
}

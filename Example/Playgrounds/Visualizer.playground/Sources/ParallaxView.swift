import Parallaxer
import RxSwift
import UIKit

// Keep floating-point noise out of the readouts without rounding the progress used for layout.
func displayValue(_ value: Any) -> String {
    guard let number = value as? NSNumber else { return String(describing: value) }
    return String(format: "%.4g", number.doubleValue)
}

/// Each operation adds a row to the same chain. Subscribe once at the end.
///
///     @MainActor
///     func showExample(in view: ParallaxView) {
///         Observable.just(0.25)
///             .parallax(over: .unit, visualizer: view)
///             .parallaxMorph(with: .reverse, visualizer: view)
///             .subscribe()
///             .disposed(by: view.disposeBag)
///     }
public final class ParallaxView: UIScrollView {
    public let disposeBag = DisposeBag()
    private let stackView = UIStackView()

    public override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(red: 29/255, green: 33/255, blue: 38/255, alpha: 1)
        stackView.axis = .vertical
        stackView.spacing = 24
        stackView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stackView)
        NSLayoutConstraint.activate([
            stackView.leadingAnchor.constraint(equalTo: contentLayoutGuide.leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: contentLayoutGuide.trailingAnchor),
            stackView.topAnchor.constraint(equalTo: contentLayoutGuide.topAnchor),
            stackView.bottomAnchor.constraint(equalTo: contentLayoutGuide.bottomAnchor),
            stackView.widthAnchor.constraint(equalTo: frameLayoutGuide.widthAnchor)
        ])
    }

    /// The playground constructs this view programmatically.
    required init?(coder: NSCoder) {
        return nil
    }

    func addRow(title: String) -> ParallaxTransformView {
        let label = UILabel()
        label.text = title
        label.textColor = .white
        label.numberOfLines = 3
        label.font = .monospacedDigitSystemFont(ofSize: 16, weight: .semibold)

        let row = ParallaxTransformView()
        let group = UIStackView(arrangedSubviews: [label, row])
        group.axis = .vertical
        group.spacing = 6
        stackView.addArrangedSubview(group)
        return row
    }
}

/// Layout and input can change independently. Reuse the latest sample on resize.
final class ParallaxTransformView: UIView {
    private static let cursorSize = CGSize(width: 5, height: 20)
    private static let normal = UIColor(red: 32/255, green: 203/255, blue: 204/255, alpha: 1)
    private static let outside = UIColor(red: 247/255, green: 161/255, blue: 5/255, alpha: 1)

    private let ruler = UIView()
    let cursorView = UIView()
    let cursorLabel = UILabel()
    private var sample: Sample?

    private struct Sample {
        let progress: ParallaxProgress
        let text: String

        init?<T>(_ transform: ParallaxTransform<T>) {
            let percentage = transform.position * 100
            guard percentage.isFinite else { return nil }
            let value = transform.parallaxValue()
            if let scalar = value as? any FloatingPoint, !scalar.isFinite { return nil }
            if let point = value as? CGPoint, !point.x.isFinite || !point.y.isFinite { return nil }

            progress = transform.progress
            text = "\(displayValue(value)) (\(displayValue(percentage))%)"
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        ruler.backgroundColor = UIColor(red: 104/255, green: 106/255, blue: 108/255, alpha: 1)
        cursorLabel.font = .monospacedDigitSystemFont(ofSize: 14, weight: .medium)
        cursorView.isHidden = true
        cursorLabel.isHidden = true
        addSubview(ruler)
        addSubview(cursorView)
        addSubview(cursorLabel)
    }

    /// The playground constructs this view programmatically.
    required init?(coder: NSCoder) {
        return nil
    }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: Self.cursorSize.height + ceil(cursorLabel.font.lineHeight))
    }

    func show<T>(_ transform: ParallaxTransform<T>) {
        sample = Sample(transform)
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let viewport = bounds
        let origin = viewport.origin
        let width = viewport.size.width
        let size = Self.cursorSize
        let valid = origin.x.isFinite && origin.y.isFinite && width.isFinite && viewport.maxX.isFinite
        ruler.frame = valid
            ? CGRect(x: origin.x, y: origin.y + size.height / 2 - 1, width: width, height: 2)
            : .zero

        guard let sample = sample, valid, width >= size.width else {
            cursorView.isHidden = true
            cursorLabel.isHidden = true
            return
        }
        let half = size.width / 2
        let center = sample.progress.morph(with: .clampToUnitInterval).value(from: half, to: width - half)
        let color = (0...1).contains(sample.progress.position) ? Self.normal : Self.outside

        cursorView.frame = CGRect(x: origin.x + (center - half), y: origin.y,
                                  width: size.width, height: size.height)
        cursorView.backgroundColor = color
        cursorView.isHidden = false

        cursorLabel.text = sample.text
        cursorLabel.textColor = color
        let labelWidth = min(width, ceil(cursorLabel.intrinsicContentSize.width))
        let x = min(max(0, center - labelWidth / 2), width - labelWidth)
        cursorLabel.frame = CGRect(x: origin.x + x, y: origin.y + size.height,
                                   width: labelWidth, height: ceil(cursorLabel.font.lineHeight))
        cursorLabel.isHidden = false
    }
}

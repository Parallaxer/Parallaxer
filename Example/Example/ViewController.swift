import UIKit

final class ViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        overrideUserInterfaceStyle = .dark

        let title = UILabel()
        title.font = .boldSystemFont(ofSize: UIFont.preferredFont(forTextStyle: .largeTitle).pointSize)
        title.text = "Parallaxer"
        title.textColor = .white

        let hint = UILabel()
        hint.font = .preferredFont(forTextStyle: .subheadline)
        hint.textColor = .lightGray
        hint.numberOfLines = 0
        hint.text = "Drag the slider to compare the five transforms."

        let header = UIStackView(arrangedSubviews: [title, hint])
        header.axis = .vertical
        header.spacing = 6
        header.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(header)

        let demo = InteractiveParallaxView.makeExample()
        view.backgroundColor = demo.backgroundColor
        demo.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(demo)

        let column = view.readableContentGuide
        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            header.leadingAnchor.constraint(equalTo: column.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: column.trailingAnchor),
            demo.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 16),
            demo.leadingAnchor.constraint(equalTo: column.leadingAnchor),
            demo.trailingAnchor.constraint(equalTo: column.trailingAnchor),
            demo.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])
    }
}

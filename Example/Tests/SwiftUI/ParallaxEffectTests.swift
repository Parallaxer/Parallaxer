import XCTest
import SwiftUI
import Parallaxer
@testable import ParallaxerSwiftUI

private struct Sample: View {
    let reveal: Double
    let pulse: Double
    var body: some View { EmptyView() }
}

final class ParallaxEffectTests: XCTestCase {
    @MainActor
    func testAnimatedInput() throws {
        let bounds = try XCTUnwrap(ParallaxInterval<Double>(from: 0.25, to: 1))
        var effect = ParallaxEffect(source: EmptyView(), animatableData: 0) { _, p in
            Sample(reveal: p.window(bounds).morph(with: .clampToUnitInterval).position,
                   pulse: p.morph(with: .oscillate(numberOfTimes: 1)).position)
        }
        for x in [0.0, 0.5, 1, 0.5, 0.5, 0] {
            effect.animatableData = x
            let result = effect.body
            let expected: Double = x == 0.5 ? 1.0 / 3.0 : x
            XCTAssertEqual(result.reveal, expected, accuracy: 1e-12)
            XCTAssertEqual(result.pulse, x == 0.5 ? 1 : 0, accuracy: 1e-12)
        }
        _ = EmptyView().parallaxEffect(progress: ParallaxProgress(position: 0)) {
            view, p in view.opacity(p.position)
        }
    }
}

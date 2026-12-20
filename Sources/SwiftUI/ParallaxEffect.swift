import SwiftUI
#if SWIFT_PACKAGE
import Parallaxer
#endif

struct ParallaxEffect<Source: View, Result: View>: View, Animatable {
    let source: Source
    var animatableData: Double
    let render: (Source, ParallaxProgress) -> Result

    var body: Result {
        render(source, ParallaxProgress(position: animatableData))
    }
}

extension View {
    /// Evaluate the mapping at each animated input. The caller controls the transaction.
    public func parallaxEffect<Result: View>(
        progress: ParallaxProgress,
        @ViewBuilder content: @escaping (Self, ParallaxProgress) -> Result
    ) -> some View {
        ParallaxEffect(source: self, animatableData: progress.position, render: content)
    }
}

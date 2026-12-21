# Migrating to failable intervals

Parallaxer 5.0.0 breaks source and binary compatibility. Rebuild dependents.
When moving from CocoaPods, [add the SwiftPM products](../../README.md#install-with-swift-package-manager)
to each target. Keep `import Parallaxer` for core types. Add `import ParallaxerRxSwift`,
`import ParallaxerCombine` or `import ParallaxerSwiftUI` where you use those adapters.
The RxSwift product requires RxSwift 6.9 or later in the 6.x series.

## Update interval construction

Remove `try` from interval construction and handle an absent interval explicitly.

```swift
import Parallaxer

func offset(input: Double, width: Double) -> Double? {
    guard input.isFinite, width.isFinite,
          let bounds = ParallaxInterval(from: 0.0, to: width) else { return nil }
    return ParallaxTransform(interval: bounds, parallaxValue: input)
        .progress.value(from: 0.0, to: -40.0)
}
```

Equal endpoints return `nil`. Reversed bounds and extrapolation are valid. Check
finite measurements and arithmetic in the application. Use `.unit` for 0 through 1
and `progress.value(from:to:)` for a constant destination.

`ParallaxError` and all six `interval(from:to:)` factories on `ParallaxInterval.rx`,
`ObservableType` and `AnyPublisher` are removed. For live RxSwift and Combine input,
map widths to optional intervals and keep missing settings in the stream.

```swift
let bounds = widths.map { ParallaxInterval(from: 0.0, to: $0) }
let transforms = inputs.parallax(whenAvailable: bounds)
```

Use RxSwift observables or Combine publishers with failure type `Never` for this
example. Both streams emit `Double` values. With input 20 and widths 100, 0 and 200, the positions are 0.2, nil and 0.1.
Decide how the UI handles an unavailable value. Filtering it out can preserve stale
geometry. For terminal validation, raise your own error at the application boundary.
Upstream failures still terminate the stream.

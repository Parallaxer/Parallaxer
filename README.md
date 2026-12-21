# Parallaxer

Map a changing value to coordinated effects in Swift. One scroll offset can control a toolbar's height, a backdrop's position and a title's opacity.

**Next major release (unreleased)** — Interval construction is now failable. This checkout removes `ParallaxError` and all six RxSwift and Combine interval factories. These changes break source and binary compatibility. [Migrate your calls](docs/migration/failable-intervals.md) and rebuild dependents.

## Installation

### Choosing a product

| Use | SwiftPM product and module | CocoaPods subspec |
| --- | --- | --- |
| Intervals, transforms and progress | `Parallaxer` | `Parallaxer/Base` |
| RxSwift operators | `ParallaxerRxSwift` | `Parallaxer/RxSwift` |
| Combine operators | `ParallaxerCombine` | `Parallaxer/Combine` |
| SwiftUI modifier | `ParallaxerSwiftUI` | `Parallaxer/SwiftUI` |

**Swift Package Manager** requires Swift tools 5.9 and targets macOS 10.15 or iOS 13 and later. Add a checkout of [this repository](https://github.com/Parallaxer/Parallaxer.git) as a local package. Select `Parallaxer` and any adapters your target needs. The examples use SwiftPM imports.

**[CocoaPods](https://github.com/CocoaPods/CocoaPods)** uses Swift 5 and a single `import Parallaxer` for all subspecs. Omit the adapter imports and keep the framework imports such as `import RxSwift`. Base and RxSwift support iOS 10 and later. Combine and SwiftUI require iOS 13 or later. The default pod includes Base and RxSwift. Adjust the path to your checkout.

```ruby
use_frameworks!
pod 'Parallaxer', :path => '../Parallaxer'
```

## Run the SwiftUI demo and previews

With Xcode 15 or later and CocoaPods installed, run these commands from the repository root.

```sh
cd Example
pod install
open Example.xcworkspace
```

Choose the **Example** scheme and an iOS simulator. Open [VisualizerView.swift](Example/Example/VisualizerView.swift) and show the canvas to try the SwiftUI previews.

- **Interactive** starts at 35 on the **Transforms** tab. Tap **Oscillate** and drag from 0 to 100 to see three complete wingbeats. Oscillate uses the full normalized input, so the wings keep moving even when Clamp reaches a limit. The reset button returns to 35.
- **Curves** moves five icons along matching tracks. The shared window maps inputs 25 through 75 to 0% through 100%. Drag past 75 and watch the cloud wrap to the start, the bird turn back and the peaks move past 0%. Ease In Out stays at 100% and Custom fade stays at 0%.
- **Fixed input** uses 7 on a scale from 0 to 10. Compare it with 70 in the interactive preview. Both produce the same positions.

Press **⌘R** to run the interactive example on iOS 15 or later. If the canvas reports “New build system required” after updating an open project, close and reopen `Example.xcworkspace`.

The slider pans the camera across the entire scene. The foreground pines travel twice as far as the wooded hills, and the mountains move more slowly still. Switching tabs keeps the camera in place.

Each row shares a color and icon with its object. Tap a row to label the effect it controls. Tap again to hide the label.

| Scene effect | Transforms | Curves |
| --- | --- | --- |
| Gold sun height | Normalize | Shared window |
| Light on the coral peaks | Relate | Reverse |
| Blue birds' wingbeat | Oscillate × 3 | Mirror |
| Light on the mint pines | Clamp | Ease In Out |
| Violet star glow | Focus | Custom fade |
| Pink cloud drift | Camera only | Wrap |

On **Transforms**, Focus measures daylight and the stars fade linearly as the sun rises from input 25 to 75. The Focus readout still shows values below 0% and above 100%. Clamp limits the light on the pines as the trees continue past the hills.

On **Curves**, Custom fade shows the remaining starlight as `(1 − p)²`, where `p` is the window progress clamped to 0…1. At input 50 the stars have 50% opacity on Transforms and 25% on Curves.

Mirror reverses the wing stroke at 25 and 75. The clouds repeat so the sky stays continuous each time Wrap resets. The solid section of each [track](Example/Example/CurvePanel.swift) spans 0% to 100%. The dotted extensions show where Reverse can travel outside that range.

[SunsetView.swift](Example/Example/SunsetView.swift) uses normalized input for camera travel and the outputs from [Visualizer.swift](Example/Example/Visualizer.swift) for each object's effect.

## Overview

A `ParallaxTransform` combines a `ParallaxInterval` with a position. Position 0 marks the start and 1 marks the end. Positions outside that range extrapolate. For example, on a 12-mile journey, mile 6 gives position 0.5 and mile 15 gives 1.25.

`ParallaxInterval(from:to:)` accepts endpoints in either direction and returns `nil` only when they compare equal. Remove `try` or `try?` and bind fixed bounds once. For floating-point inputs from 0 to 1, use the nonoptional `.unit`.

```swift
import Parallaxer

if let route = ParallaxInterval(from: 0.0, to: 12.0) {
    for mile in [6.0, 15.0] {
        let trip = ParallaxTransform(interval: route, parallaxValue: mile)
        print(trip.position) // 0.5, then 1.25
    }
}
```

Each operation returns a new transform.

- `relate(to:)` keeps the position and changes the destination interval. The destination can have a different value type.
- `morph(with:)` applies a `PositionCurve` to the position and keeps the interval.
- `focus(on:)` recomputes the position on a new interval in the original units. Scalars retain their value within floating-point precision. Points project onto the destination line.

Call `parallaxValue()` to read the resulting value, or reuse the transform's `progress` to drive multiple outputs.

## Usage

### Mapping a scroll offset

Take the content height, viewport height and adjusted insets from one layout snapshot. Check measurements and derived values for finiteness. Even subtracting two finite endpoints can overflow.

Pass the vertical content offset as `offset` and the indicator height as `indicator`. Use the result as the indicator's center in viewport coordinates. Clamping keeps it visible during overscroll. An indicator that fits exactly stays centered. Hide it on `nil`, for example when there is no room to scroll.

```swift
import CoreGraphics
import Parallaxer

func indicatorY(offset: CGFloat, content: CGFloat, height: CGFloat,
                top: CGFloat, bottom: CGFloat, indicator: CGFloat) -> CGFloat? {
    guard offset.isFinite, content.isFinite, height.isFinite,
          top.isFinite, bottom.isFinite, indicator.isFinite,
          height >= indicator, indicator >= 0 else { return nil }
    let start = -top
    let end = content - height + bottom
    guard end > start, (end - start).isFinite,
          let bounds = ParallaxInterval(from: start, to: end) else { return nil }
    let progress = ParallaxTransform(interval: bounds, parallaxValue: offset).progress
    guard progress.position.isFinite else { return nil }
    let half = indicator / 2
    let travel = height - indicator
    return progress.morph(with: .clampToUnitInterval)
        .value(from: half, to: half + travel)
}
```

### Composing motion

Use `progress.window(active)` to express progress within a `ParallaxInterval<Double>` in progress coordinates. A window from 0.25 to 0.75 maps the middle half of the motion to 0 through 1. Windows can nest or run backward and extrapolate by default.

Apply curves in call order with `morph(with:)`. Clamp before easing to pin overscroll to the endpoints. Choose `.wrap` for repeating motion, `.mirror` for alternating travel and `.reverse` to invert progress. Use `value(from:to:)` to interpolate a scalar, point or custom `Parallaxable` value. Equal output endpoints produce a constant value.

In SwiftUI, `parallaxEffect(progress:content:)` evaluates the mapping at each intermediate position as SwiftUI animates the input.

### Responding to changes with RxSwift or Combine

Pass a fixed interval to `parallax(over:)` for one output per input. The same choice between a fixed setting and a stream applies to `parallaxRelate(to:)`, `parallaxMorph(with:)` and `parallaxFocus(on:)`.

Dynamic operators subscribe to the setting first. They wait for both streams to emit, then recompute on changes to either using the latest pair. If both streams replay synchronously, each input uses the final synchronous setting. Publish bounds, focus and destinations from the same layout pass together in one snapshot.

### Recovering when bounds disappear

Use `map` to send optional intervals to `parallax(whenAvailable:)`. A delivered `nil` clears the old bounds. Filtering it out with `compactMap` leaves stale bounds in use. Once input arrives, each update during the gap yields `nil`. When bounds return, the operator reuses the latest input immediately.

Both examples send the input 20 once. The live width changes produce positions `[0.2, nil, 0.1]`.

```swift
import Parallaxer
import ParallaxerRxSwift
import RxSwift

let widths = PublishSubject<Double>()
let bounds = widths.map { ParallaxInterval(from: 0.0, to: $0) }
let subscription = Observable.just(20.0).parallax(whenAvailable: bounds)
    .subscribe(onNext: { print($0?.position as Any) })
[100.0, 0, 200].forEach(widths.onNext)
subscription.dispose()
```

```swift
import Combine
import Parallaxer
import ParallaxerCombine

let sizes = PassthroughSubject<Double, Never>()
let intervals = sizes.map { ParallaxInterval(from: 0.0, to: $0) }
let token = Just(20.0).parallax(whenAvailable: intervals)
    .sink { print($0?.position as Any) }
[100.0, 0, 200].forEach(sizes.send)
token.cancel()
```

Upstream errors still end the stream. Two infallible Combine publishers keep the failure type `Never`. Combine's usual demand rules apply. A `PassthroughSubject` can drop a `nil` sent without demand. If every invalidation matters, maintain demand or send a complete snapshot with each input.

### Rejecting invalid configuration

If invalid bounds must stop processing, define an error in your app. For example, a calibration file might require a finite, nonzero span.

```swift
import Parallaxer

enum CalibrationError: Error { case invalidBounds(Double, Double) }

func calibration(_ start: Double, _ end: Double) throws -> ParallaxInterval<Double> {
    guard (end - start).isFinite,
          let bounds = ParallaxInterval(from: start, to: end) else {
        throw CalibrationError.invalidBounds(start, end)
    }
    return bounds
}
```

Use `ends.map { try calibration(0, $0) }` in RxSwift or `ends.tryMap { try calibration(0, $0) }` in Combine. Both terminate on the first invalid pair. Combine's `tryMap` changes the failure type to `Error`.

### [PhotoBook](https://github.com/Parallaxer/PhotoBook) example project

Check out [PhotoBook](https://github.com/Parallaxer/PhotoBook), an example project which showcases
the Parallaxer framework.

## License

Parallaxer is maintained by [Clifton Roberts](mailto:clifton.roberts@me.com) and released
under the MIT license. See LICENSE for details.

# Parallaxer

Map a changing value to coordinated effects in Swift. One scroll offset can control a toolbar's height, a backdrop's position and a title's opacity.

## Installation

### Choosing a product

| Use | SwiftPM product and module | CocoaPods subspec |
| --- | --- | --- |
| Intervals, transforms and progress | `Parallaxer` | `Parallaxer/Base` |
| RxSwift operators | `ParallaxerRxSwift` | `Parallaxer/RxSwift` |
| Combine operators | `ParallaxerCombine` | `Parallaxer/Combine` |
| SwiftUI modifier | `ParallaxerSwiftUI` | `Parallaxer/SwiftUI` |

**Swift Package Manager** requires Swift tools 5.9 and targets macOS 10.15 or iOS 13 and later. Add [this repository](https://github.com/Parallaxer/Parallaxer.git) as a package dependency. Select `Parallaxer` and any adapters your target needs, then import the corresponding modules.

**[CocoaPods](https://github.com/CocoaPods/CocoaPods)** uses Swift 5 and a single `import Parallaxer` for all subspecs. Base and RxSwift support iOS 10 and later. Combine and SwiftUI require iOS 13 or later. The default pod includes Base and RxSwift.

```ruby
use_frameworks!
pod 'Parallaxer'
```

## Overview

A `ParallaxTransform` combines a `ParallaxInterval` with a position. Position 0 marks the start and 1 marks the end. Positions outside that range extrapolate. For example, on a 12-mile journey, mile 6 gives position 0.5 and mile 15 gives 1.25.

An interval's `from` and `to` endpoints can run in either direction. Equal endpoints throw `ParallaxError.zeroLengthInterval`. For floating-point inputs from 0 to 1, use `.unit`.

Each operation returns a new transform.

- `relate(to:)` keeps the position and changes the destination interval. The destination can have a different value type.
- `morph(with:)` applies a `PositionCurve` to the position and keeps the interval.
- `focus(on:)` recomputes the position on a new interval in the original units. Scalars retain their value within floating-point precision. Points project onto the destination line.

Call `parallaxValue()` to read the resulting value, or reuse the transform's `progress` to drive multiple outputs.

## Usage

### Mapping a scroll offset

Take the content height, viewport height and adjusted top and bottom insets from one layout snapshot. Pass the vertical content offset as `offset` and the indicator height as `indicator`. Use the result as the indicator's center in viewport coordinates. Clamping keeps it fully visible during overscroll. Hide it if the function returns `nil`, for example when there is no room to scroll.

```swift
import CoreGraphics
import Parallaxer

func indicatorY(offset: CGFloat, content: CGFloat, height: CGFloat,
                top: CGFloat, bottom: CGFloat, indicator: CGFloat) -> CGFloat? {
    let start = -top
    let end = content - height + bottom
    guard [offset, start, end, height, indicator].allSatisfy({ $0.isFinite }),
          end > start, height >= indicator, indicator >= 0,
          let bounds = try? ParallaxInterval(from: start, to: end) else { return nil }
    return ParallaxTransform(interval: bounds, parallaxValue: offset).progress
        .morph(with: .clampToUnitInterval)
        .value(from: indicator / 2, to: height - indicator / 2)
}
```

### Composing motion

Use `progress.window(active)` to express progress within a `ParallaxInterval<Double>` in progress coordinates. A window from 0.25 to 0.75 maps the middle half of the motion to 0 through 1. Windows can nest or run backward and extrapolate by default.

Apply curves in call order with `morph(with:)`. Clamp before easing to pin overscroll to the endpoints. Choose `.wrap` for repeating motion, `.mirror` for alternating travel and `.reverse` to invert progress. Use `value(from:to:)` to interpolate a scalar, point or custom `Parallaxable` value. Equal output endpoints produce a constant value.

In SwiftUI, `parallaxEffect(progress:content:)` evaluates the mapping at each intermediate position as SwiftUI animates the input.

### Responding to changes with RxSwift or Combine

Pass a fixed interval to `parallax(over:)` for one output per input. The same choice between a fixed setting and a stream applies to `parallaxRelate(to:)`, `parallaxMorph(with:)` and `parallaxFocus(on:)`.

Dynamic operators subscribe to the setting first. They wait for both streams to emit, then recompute on changes to either using the latest pair, subject to Combine demand. If both streams replay synchronously, each input uses the final synchronous setting. Send a single stream of paired snapshots when every pair matters.

Use `parallax(whenAvailable:)` with a stream of optional intervals for temporary gaps in layout. Send `nil` to invalidate the old bounds. Once an input exists, unavailable bounds yield `nil` on each update. The next valid interval recomputes from the latest input immediately. A failure still ends the stream, including equal endpoints supplied to the strict `.interval(from:to:)` factory.

### [PhotoBook](https://github.com/Parallaxer/PhotoBook) example project

Check out [PhotoBook](https://github.com/Parallaxer/PhotoBook), an example project which showcases
the Parallaxer framework.

## License

Parallaxer is maintained by [Clifton Roberts](mailto:clifton.roberts@me.com) and released
under the MIT license. See LICENSE for details.

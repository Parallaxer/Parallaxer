# Parallaxer

<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/demo/sunset.png">
  <img src="docs/demo/sunset.webp" alt="The SwiftUI demo pans across a mountain lake as the slider moves from 0 to 100 and back. Five tracks follow the sun, peaks, stars, pines and birds.">
</picture>

**Turn one gesture into coordinated motion in Swift.** The pines glide past the hills, the stars fade and the birds beat their wings three times. Drag back to reverse it all.

[**Download the demo**](https://github.com/Parallaxer/Parallaxer/archive/refs/heads/main.zip) and unzip it. Open [Example/Example.xcodeproj](Example/Example.xcodeproj) in Xcode 15.4+, choose the **Example** scheme and an iOS 15+ simulator, then press **⌘R**. Tap **Oscillate** to follow the birds.

## Install with Swift Package Manager

In Xcode, choose **File → Add Package Dependencies** and paste this URL.

```text
https://github.com/Parallaxer/Parallaxer.git
```

Choose **5.0.0** and add **Parallaxer** to your target.

<details>
<summary>Package.swift and optional products</summary>

In `Package.swift`, add this entry to the package’s `dependencies` array.

```swift
.package(url: "https://github.com/Parallaxer/Parallaxer.git", from: "5.0.0")
```

Then add the product to your target’s `dependencies` array.

```swift
.product(name: "Parallaxer", package: "Parallaxer")
```

Add and import any adapters you need.

- `ParallaxerSwiftUI` evaluates a mapping as SwiftUI animates its input.
- `ParallaxerCombine` maps Combine publishers.
- `ParallaxerRxSwift` maps RxSwift observables. Only this product links RxSwift (6.9 or later in the 6.x series).

</details>

Swift tools 5.9 · iOS 13+ · macOS 10.15+ · [Migrating to 5.0](docs/migration/failable-intervals.md)

## Build the sunset

### 1. Pan two layers

As the slider moves from 0 to 1, the pines move left twice as far as the hills.

```swift
import Parallaxer

let pan = ParallaxProgress(
    position: 0.25
)
let x = pan.value(from: 1.0, to: -1)

let hills = 33 * x  // 16.5
let pines = 66 * x  // 33.0
```

### 2. Add three wingbeats

Reuse `pan`. As it moves from 0 to 1, the wings sweep from 5 to −3 and back three times.

```swift
let wingLift = pan.morph(
    with: .oscillate(numberOfTimes: 3)
).value(from: 5.0, to: -3)
```

### 3. Fade the stars

Fade the stars from 25% to 75% of the drag. Clamp the window to keep opacity between 0 and 1.

```swift
if let dawn = ParallaxInterval(
    from: 0.25, to: 0.75
) {
    let day = pan.window(dawn).morph(
        with: .clampToUnitInterval
    )
    print(day.value(from: 1.0, to: 0))
}
```

Change `position` to `0.5` for half opacity or `0.75` for a clear sky.

<details>
<summary>Drive the pan with a scroll offset</summary>

Map the first 200 points of scrolling to the full pan. Equal endpoints return `nil`. Reversed endpoints work too.

```swift
import Parallaxer

if let range = ParallaxInterval(from: 0.0, to: 200.0) {
    let scroll = ParallaxTransform(interval: range, parallaxValue: 50.0)
    let pan = scroll.progress.morph(with: .clampToUnitInterval)
    print(pan.position)  // 0.25
}
```

</details>

<details>
<summary>Try a slider and an animated flight in SwiftUI</summary>

Add `ParallaxerSwiftUI` alongside `Parallaxer` and show `Flight()`. Drag the slider or tap **Fly**. The modifier evaluates the flight path at each intermediate position.

```swift
import Parallaxer
import ParallaxerSwiftUI
import SwiftUI

struct Flight: View {
    @State private var position = 0.0

    var body: some View {
        VStack(spacing: 32) {
            Image(systemName: "paperplane.fill")
                .parallaxEffect(progress: .init(position: position)) { plane, pan in
                    let lift = pan.morph(with: .oscillate(numberOfTimes: 3))
                    plane.offset(x: pan.value(from: -100, to: 100),
                                 y: lift.value(from: 0, to: -24))
                }
            Slider(value: $position)
            Button("Fly") {
                withAnimation(.linear(duration: 3)) {
                    position = position < 0.5 ? 1 : 0
                }
            }
        }
        .padding(32)
    }
}
```

</details>

<details>
<summary>Compare curves on the same input</summary>

In the demo, choose **Curves** and drag past 75. The clouds wrap, the wings turn back and the stars stay dark.

```swift
import Parallaxer

let pan = ParallaxProgress(position: 0.875)
if let dawn = ParallaxInterval(from: 0.25, to: 0.75) {
    let local = pan.window(dawn)                 // 1.25
    let clouds = local.morph(with: .wrap)        // 0.25
    let wings = local.morph(with: .mirror)       // 0.75
    let stars = local.morph(with: .clampToUnitInterval)
        .morph(with: .custom { p in (1 - p) * (1 - p) })
    print(clouds.position, wings.position, stars.position)  // 0.25 0.75 0.0
}
```

</details>

<details>
<summary>Map a stream with Combine or RxSwift</summary>

Reverse daylight to get star opacity. Both examples emit `1.0`, `0.5`, then `0.0`.

**Combine** · Add `ParallaxerCombine` to your target.

```swift
import Combine
import Parallaxer
import ParallaxerCombine

let token = [0.0, 0.5, 1.0].publisher
    .parallax(over: .unit)
    .parallaxMorph(with: .reverse)
    .parallaxValue()
    .sink { print($0) }
```

**RxSwift** · Add `ParallaxerRxSwift` to a target that uses RxSwift.

```swift
import Parallaxer
import ParallaxerRxSwift
import RxSwift

let subscription = Observable.from([0.0, 0.5, 1.0])
    .parallax(over: .unit)
    .parallaxMorph(with: .reverse)
    .parallaxValue()
    .subscribe(onNext: { print($0) })
```

For changing layouts, [handle missing bounds](docs/migration/failable-intervals.md) with `parallax(whenAvailable:)`.

</details>

[Transforms](Example/Example/Visualizer.swift) · [Scene drawing](Example/Example/SunsetView.swift) · [SwiftUI previews](Example/Example/VisualizerView.swift) · [PhotoBook](https://github.com/Parallaxer/PhotoBook)

Maintained by [Clifton Roberts](mailto:clifton.roberts@me.com) · [MIT license](LICENSE.md)

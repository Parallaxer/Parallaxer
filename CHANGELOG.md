# 5.0.0

### Breaking changes

- `ParallaxInterval.init?(from:to:)` returns `nil` for equal endpoints. This breaks source and binary compatibility even for valid bounds. Remove `try`, bind fixed intervals once or use `.unit`, and rebuild dependents. For constant outputs, pass the equal endpoints to `progress.value(from:to:)`.
- Remove `ParallaxError` and all six `interval(from:to:)` factories, two overloads each on `ParallaxInterval.rx`, `ObservableType` and `AnyPublisher`. For temporary gaps, `map` measurements to optional intervals and pass them to `parallax(whenAvailable:)`. To stop on invalid bounds, raise an application error during validation. See the [migration guide](docs/migration/failable-intervals.md).

### Compatibility

- Dynamic RxSwift and Combine operators subscribe to configuration first. When both streams emit synchronously on subscription, each input now uses the final synchronous setting. Some operators previously applied every setting to the last input. Send one stream of paired snapshots if every pair matters.

### Enhancements

- Add SwiftPM products for the core library, RxSwift, Combine and SwiftUI. Open `Example/Example.xcodeproj` directly to run the demo and hosted tests with SwiftPM.
- Support fixed settings and temporary interval unavailability in RxSwift and Combine.
- Add progress windows, direct interpolation, unit intervals and explicit wrap, mirror and reverse curves.
- Rewrite the iOS demo in SwiftUI and replace the two playground pages with interactive and fixed-input previews in [VisualizerView.swift](Example/Example/VisualizerView.swift).
- Add a Curves preview and tab with a shared progress window and five matching tracks for Wrap, Mirror, Reverse, Ease In Out and a custom curve. Tap a row to label its color-coded object in the scene.
- Use Mirror for the wing stroke and Wrap for repeating clouds on Curves. The sun rises steadily with the shared window.
- Use Oscillate for three full wingbeats across the slider. Fade the stars as the sun rises, linearly with Focus and quadratically with Custom fade.

### Bug Fixes

- Keep the demo's foreground moving faster than the distant scenery across the full slider range on both tabs. The operator curves control lighting, sun height and wingbeats independently of camera travel.
- Fix a rounding error that could wrap a diagonal `CGPoint` endpoint to nearly 1. Point projection now scales very small and large spans before squaring. Interpolation returns the original endpoints at positions 0 and 1.
- Preserve synchronous inputs when configuration is immediately available.
- Keep each Visualizer row in sync with one input sample. The cursor hides when space is insufficient, centers at an exact fit and reappears on resize without a new input.

# 4.0.0

### Breaking

- Parallaxer has been rewritten to support other value propagation architectures, and is now fully integrated with RxSwift.
  [#12](https://github.com/Parallaxer/Parallaxer/pull/12)
  
### Enhancements

- None

### Bug Fixes

- None

# 3.0.2

### Breaking

- None

### Enhancements

- None

### Bug Fixes

- Fix wrong version number in podspec.

# 3.0.1

### Breaking

- None

### Enhancements

- Modernized project for Swift 4.2.

### Bug Fixes

- None

# 3.0.0

### Breaking

- Modernized code and project for Swift 4.0.
  [#7](https://github.com/Parallaxer/Parallaxer/pull/7)

### Enhancements

- Updated `README` with Cocoapods integration and Swift 3.0 requirement.
  [#6](https://github.com/Parallaxer/Parallaxer/pull/6)

### Bug Fixes

- None

# 2.1.0

### Breaking

- Support for Swift in Xcode v8 beta 6.
  [#4](https://github.com/Parallaxer/Parallaxer/pull/4)

### Enhancements

- Update tests such that generic types are specified implicitly.
  [#3](https://github.com/Parallaxer/Parallaxer/pull/3)

### Bug Fixes

- None

# 2.0.0

### Breaking

- API changes:
  [#1](https://github.com/Parallaxer/Parallaxer/pull/1)
    - `onChange` is now `change`
    - `ParallaxEffect(interval:progressCurve:isClamped:onChange:)` shortened to
      `ParallaxEffect(over:curve:clamped:change:)`
    - `addEffect(subinterval:)` is now `addEffect(toSubinterval:)`

### Enhancements

- Cleaned up tests.
  [#1](https://github.com/Parallaxer/Parallaxer/pull/1)

### Bug Fixes

- None

# 1.0.0

First release.

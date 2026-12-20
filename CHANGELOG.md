# Master

### Compatibility

- Dynamic RxSwift and Combine operators subscribe to configuration first. When both streams emit synchronously on subscription, each input now uses the final synchronous setting. Some operators previously applied every setting to the last input. Send one stream of paired snapshots if every pair matters.
- The Combine interval factory is defined on `AnyPublisher`. If you used `P.interval(from:to:)` on a generic `Publisher` in the earlier Combine implementation, use `.interval(from:to:)` where Swift can infer the type or qualify it with `AnyPublisher<ParallaxInterval<Double>, ParallaxError>` for a `Double` input.

### Enhancements

- Add SwiftPM products for Base, RxSwift, Combine and SwiftUI, with optional Combine and SwiftUI subspecs for CocoaPods.
- Support fixed settings and temporary interval unavailability in RxSwift and Combine.
- Add progress windows, direct interpolation, unit intervals and explicit wrap, mirror and reverse curves.

### Bug Fixes

- Preserve synchronous inputs when configuration is immediately available.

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

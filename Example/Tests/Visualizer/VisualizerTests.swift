@testable import Example
import Parallaxer
import RxSwift
import UIKit
import XCTest

final class VisualizerTests: XCTestCase {
    @MainActor
    func testMainStoryboardShowsLiveTransforms() throws {
        let storyboard = UIStoryboard(name: "Main", bundle: .main)
        let controller = try XCTUnwrap(storyboard.instantiateInitialViewController() as? ViewController)
        let view = try XCTUnwrap(controller.view)
        view.frame = CGRect(x: 0, y: 0, width: 375, height: 667)
        view.layoutIfNeeded()
        let demo = try XCTUnwrap(view.subviews.compactMap { $0 as? InteractiveParallaxView }.first)
        let stack = try XCTUnwrap(demo.visualizer.subviews.compactMap { $0 as? UIStackView }.first)
        let rows = stack.arrangedSubviews.compactMap {
            ($0 as? UIStackView)?.arrangedSubviews.last as? ParallaxTransformView
        }
        XCTAssertEqual(rows.count, 5)
        XCTAssertTrue(rows.allSatisfy { !$0.cursorView.isHidden })
        // The initial Float position is just below 0.35 and should display as 35%.
        XCTAssertEqual(rows.map { $0.cursorLabel.text }, [
            "35 (35%)", "2 (35%)", "2 (20%)", "2 (20%)", "9.045 (90.45%)"
        ])

        demo.slider.value = 50
        demo.slider.sendActions(for: .valueChanged)
        view.layoutIfNeeded()
        XCTAssertEqual(rows.map { $0.cursorLabel.text }, [
            "50 (50%)", "5 (50%)", "5 (50%)", "5 (50%)", "10 (100%)"
        ])

        view.frame = CGRect(x: 0, y: 0, width: 667, height: 375)
        view.layoutIfNeeded()
        XCTAssertGreaterThan(demo.visualizer.contentSize.height, demo.visualizer.bounds.height)
        XCTAssertGreaterThan(demo.visualizer.bounds.height, 0)

        demo.slider.value = 0
        demo.slider.sendActions(for: .valueChanged)
        view.layoutIfNeeded()
        XCTAssertEqual(rows.map { $0.cursorLabel.text }, [
            "0 (0%)", "-5 (0%)", "-5 (-50%)", "0 (0%)", "0 (0%)"
        ])
    }

    @MainActor
    func testCursorRecoversOnLayoutUsingLatestInput() {
        let row = ParallaxTransformView()
        row.show(ParallaxTransform(interval: .unit, parallaxValue: 0.25))

        func resize(_ width: CGFloat, expecting center: CGFloat?) {
            row.frame = CGRect(x: 0, y: 0, width: width, height: 50)
            row.layoutIfNeeded()
            XCTAssertEqual(row.cursorView.isHidden, center == nil)
            XCTAssertEqual(row.cursorLabel.isHidden, center == nil)
            if let center = center {
                XCTAssertEqual(row.cursorView.center.x, center)
            }
        }

        resize(0, expecting: nil)
        resize(4, expecting: nil)
        resize(5, expecting: 2.5)
        resize(105, expecting: 27.5)
        resize(0, expecting: nil)
        row.show(ParallaxTransform(interval: .unit, parallaxValue: 0.75))
        resize(105, expecting: 77.5)
        XCTAssertEqual(row.cursorLabel.text, "0.75 (75%)")
    }

    @MainActor
    func testOnlyTheCursorPositionClamps() {
        let row = ParallaxTransformView(frame: CGRect(x: 0, y: 0, width: 105, height: 50))
        row.show(ParallaxTransform(interval: .unit, parallaxValue: 0.25))
        row.layoutIfNeeded()
        let normal = row.cursorView.backgroundColor
        XCTAssertEqual(row.cursorLabel.text, "0.25 (25%)")

        row.show(ParallaxTransform(interval: .unit, parallaxValue: -0.25))
        row.layoutIfNeeded()
        XCTAssertEqual(row.cursorView.center.x, 2.5)
        XCTAssertEqual(row.cursorLabel.text, "-0.25 (-25%)")
        XCTAssertNotEqual(row.cursorView.backgroundColor, normal)
        XCTAssertEqual(row.cursorLabel.textColor, row.cursorView.backgroundColor)

        row.show(ParallaxTransform(interval: .unit, parallaxValue: 1.25))
        row.layoutIfNeeded()
        XCTAssertEqual(row.cursorView.center.x, 102.5)
        XCTAssertEqual(row.cursorLabel.text, "1.25 (125%)")
    }

    @MainActor
    func testNonfiniteSamplesHideUntilTheNextValidTransform() {
        let row = ParallaxTransformView(frame: CGRect(x: 0, y: 0, width: 105, height: 50))
        for position in [Double.nan, .infinity, -.infinity, .greatestFiniteMagnitude] {
            row.show(ParallaxTransform(interval: .unit, parallaxValue: 0.25))
            row.layoutIfNeeded()
            XCTAssertFalse(row.cursorView.isHidden)
            row.show(ParallaxTransform(interval: .unit, parallaxValue: position))
            row.layoutIfNeeded()
            XCTAssertTrue(row.cursorView.isHidden)
            XCTAssertTrue(row.cursorLabel.isHidden)
        }
        // Finite percentages can still exceed the range of Int.
        row.show(ParallaxTransform(interval: .unit, parallaxValue: 1e20))
        row.layoutIfNeeded()
        XCTAssertFalse(row.cursorLabel.isHidden)
        XCTAssertEqual(row.cursorView.center.x, 102.5)
    }

    @MainActor
    func testPointDestinationDisplaysTheInputProgress() throws {
        let view = ParallaxView(frame: CGRect(x: 0, y: 0, width: 105, height: 300))
        let line = try XCTUnwrap(ParallaxInterval(from: CGPoint.zero, to: CGPoint(x: 4, y: 8)))
        Observable.just(0.25)
            .parallax(over: .unit, visualizer: view)
            .parallaxRelate(to: line, visualizer: view)
            .subscribe()
            .disposed(by: view.disposeBag)
        view.layoutIfNeeded()
        let stack = try XCTUnwrap(view.subviews.compactMap { $0 as? UIStackView }.first)
        let group = try XCTUnwrap(stack.arrangedSubviews.last as? UIStackView)
        let row = try XCTUnwrap(group.arrangedSubviews.last as? ParallaxTransformView)
        XCTAssertEqual(row.cursorLabel.text, "\(CGPoint(x: 1, y: 2)) (25%)")
        XCTAssertEqual(row.cursorView.center.x, 27.5)
    }

    @MainActor
    func testSliderSendsInitialAndRepeatedValues() {
        let view = InteractiveParallaxView()
        let changes = view.sliderValues
        var values: [Float] = []
        let subscription = changes.subscribe(onNext: { values.append($0) })
        defer { subscription.dispose() }
        view.slider.value = 25
        view.slider.sendActions(for: .valueChanged)
        view.slider.sendActions(for: .valueChanged)
        XCTAssertEqual(values, [0, 25, 25])
        view.slider.value = 75
        let later = changes.subscribe(onNext: { values.append($0) })
        later.dispose()
        XCTAssertEqual(values, [0, 25, 25, 75])
    }

    @MainActor
    func testStandaloneMorphMovesBackgroundInputToMain() {
        let view = ParallaxView()
        let received = expectation(description: "rendered on main")
        let transform = ParallaxTransform(interval: .unit, parallaxValue: 0.25)
        Observable.just(transform, scheduler: ConcurrentDispatchQueueScheduler(qos: .default))
            .parallaxMorph(with: .reverse, visualizer: view)
            .subscribe(onNext: { _ in
                XCTAssertTrue(Thread.isMainThread)
                received.fulfill()
            })
            .disposed(by: view.disposeBag)
        wait(for: [received], timeout: 2)
    }

    @MainActor
    func testChainSubscribesOnceAndReleasesTheView() {
        let inputs = PublishSubject<Double>()
        var subscriptions = 0
        var positions: [Double] = []
        weak var releasedView: ParallaxView?
        autoreleasepool {
            let view = ParallaxView()
            releasedView = view
            inputs.do(onSubscribe: { subscriptions += 1 })
                .parallax(over: .unit, visualizer: view)
                .parallaxRelate(to: ParallaxInterval<Double>.unit, visualizer: view)
                .parallaxFocus(on: .unit, visualizer: view)
                .parallaxMorph(with: .reverse, visualizer: view)
                .subscribe(onNext: { positions.append($0.position) })
                .disposed(by: view.disposeBag)
            inputs.onNext(0.25)
            inputs.onNext(0.75)
            XCTAssertEqual(subscriptions, 1)
            XCTAssertEqual(positions, [0.75, 0.25])
        }
        XCTAssertNil(releasedView)
        XCTAssertFalse(inputs.hasObservers)
    }
}

extension VisualizerTests {
    @MainActor
    func testRulerCursorAndLabelFollowTheVisibleBoundsWhenTheOriginMoves() {
        let row = ParallaxTransformView(frame: CGRect(x: 0, y: 0, width: 105, height: 50))
        row.show(ParallaxTransform(interval: .unit, parallaxValue: 0.25))
        row.layoutIfNeeded()
        for origin in [CGPoint(x: 80, y: 10), CGPoint(x: -45, y: -8), .zero] {
            row.bounds.origin = origin
            row.setNeedsLayout()
            row.layoutIfNeeded()
            let rulerFrame = CGRect(x: origin.x, y: origin.y + 9, width: row.bounds.width, height: 2)
            XCTAssertTrue(row.subviews.contains { $0.frame == rulerFrame }, "Expected ruler at \(rulerFrame)")
            XCTAssertEqual(row.cursorView.center.x, origin.x + 27.5)
            XCTAssertEqual(row.cursorView.frame.minY, origin.y)
            XCTAssertTrue(row.bounds.contains(row.cursorLabel.frame))
        }
    }

    @MainActor
    func testNonfiniteDestinationHidesAnOtherwiseFinitePosition() throws {
        let row = ParallaxTransformView(frame: CGRect(x: 0, y: 0, width: 105, height: 50))
        let scalar = try XCTUnwrap(ParallaxInterval<Double>(from: 0, to: .greatestFiniteMagnitude))
        let point = try XCTUnwrap(ParallaxInterval(from: CGPoint.zero,
                                                 to: CGPoint(x: 1, y: CGFloat.greatestFiniteMagnitude)))
        let outside = ParallaxTransform(interval: .unit, parallaxValue: 2.0)
        row.show(outside)
        row.layoutIfNeeded()
        XCTAssertFalse(row.cursorView.isHidden)
        row.show(outside.relate(to: scalar))
        row.layoutIfNeeded()
        XCTAssertTrue(row.cursorView.isHidden)
        XCTAssertTrue(row.cursorLabel.isHidden)
        row.show(outside)
        row.layoutIfNeeded()
        XCTAssertFalse(row.cursorView.isHidden)
        row.show(outside.relate(to: point))
        row.layoutIfNeeded()
        XCTAssertTrue(row.cursorView.isHidden)
        XCTAssertTrue(row.cursorLabel.isHidden)

        // Multiple updates can arrive before the next layout pass.
        row.show(outside)
        row.show(ParallaxTransform(interval: .unit, parallaxValue: 0.5))
        row.layoutIfNeeded()
        XCTAssertFalse(row.cursorView.isHidden)
        XCTAssertEqual(row.cursorView.center.x, 52.5)
        XCTAssertEqual(row.cursorLabel.text, "0.5 (50%)")
    }

    @MainActor
    func testDeferredSliderSubscriptionCompletesAfterViewRelease() {
        let changes = autoreleasepool { InteractiveParallaxView().sliderValues }
        var completed = false
        let token = changes.subscribe(onNext: { _ in XCTFail("A released slider has no initial value") },
                                      onCompleted: { completed = true })
        defer { token.dispose() }
        XCTAssertTrue(completed)
    }
}

extension VisualizerTests {
    @MainActor
    func testProgrammaticViewsRejectDecodingWithoutTrapping() {
        let coder = NSCoder()
        XCTAssertNil(InteractiveParallaxView(coder: coder))
        XCTAssertNil(ParallaxView(coder: coder))
        XCTAssertNil(ParallaxTransformView(coder: coder))
    }
}

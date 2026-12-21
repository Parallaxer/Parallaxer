@testable import Example
import Parallaxer
import SwiftUI
import XCTest

final class VisualizerTests: XCTestCase {
    func testInteractiveReadouts() throws {
        let visualizer = try XCTUnwrap(Visualizer.interactive)
        XCTAssertEqual(visualizer.steps(for: 35).map(\.readout), [
            "35 (35%)", "2 (35%)", "2 (20%)", "2 (20%)", "0.2447 (2.447%)"
        ])
        XCTAssertEqual(visualizer.steps(for: 50).map(\.readout), [
            "50 (50%)", "5 (50%)", "5 (50%)", "5 (50%)", "10 (100%)"
        ])
    }

    func testFocusExtrapolatesBeforeClamping() throws {
        let visualizer = try XCTUnwrap(Visualizer.interactive)
        XCTAssertEqual(visualizer.steps(for: 0).map(\.readout), [
            "0 (0%)", "-5 (0%)", "-5 (-50%)", "0 (0%)", "0 (0%)"
        ])
        XCTAssertEqual(visualizer.steps(for: 100).map(\.readout), [
            "100 (100%)", "15 (100%)", "15 (150%)", "10 (100%)", "0 (0%)"
        ])
    }

    func testFixedPreviewUsesSevenOfTen() throws {
        let fixed = try XCTUnwrap(Visualizer.fixed)
        let interactive = try XCTUnwrap(Visualizer.interactive)
        let steps = fixed.steps(for: 7)
        XCTAssertEqual(steps.map(\.readout), [
            "7 (70%)", "9 (70%)", "9 (90%)", "9 (90%)", "0.9549 (9.549%)"
        ])
        XCTAssertEqual(steps.map(\.transform.position),
                       interactive.steps(for: 70).map(\.transform.position))
        let local = try XCTUnwrap(steps.first).transform.progress.window(fixed.window)
        XCTAssertEqual(local.position, 0.9, accuracy: 1e-12)
        XCTAssertEqual(Visualizer.Curve.reverse.apply(to: local).position, 0.1, accuracy: 1e-12)
    }

    func testCurvesUseTheSameUnclampedWindow() throws {
        let demo = try XCTUnwrap(Visualizer.interactive)
        for (input, window, wrap, mirror, reverse) in [
            (12.5, -0.25, 0.75, 0.25, 1.25),
            (25.0,  0.00, 0.00, 0.00, 1.00),
            (50.0,  0.50, 0.50, 0.50, 0.50),
            (75.0,  1.00, 0.00, 1.00, 0.00),
            (87.5,  1.25, 0.25, 0.75, -0.25)
        ] {
            let source = try XCTUnwrap(demo.steps(for: input).first)
            let local = source.transform.progress.window(demo.window)
            XCTAssertEqual(local.position, window)
            XCTAssertEqual(Visualizer.Curve.wrap.apply(to: local).position, wrap)
            XCTAssertEqual(Visualizer.Curve.mirror.apply(to: local).position, mirror)
            XCTAssertEqual(Visualizer.Curve.reverse.apply(to: local).position, reverse)
        }
    }

    func testEasingAndCustomCurvesClampBeforeMapping() {
        for (position, eased, brightness) in [
            (-0.5, 0.0, 1.0), (0.2, 0.09549150281252627, 0.64),
            (0.5, 0.5, 0.25), (1.5, 1.0, 0.0)
        ] {
            let local = ParallaxProgress(position: position)
            XCTAssertEqual(Visualizer.Curve.easeInOut.apply(to: local).position, eased, accuracy: 1e-12)
            XCTAssertEqual(Visualizer.Curve.custom.apply(to: local).position, brightness, accuracy: 1e-12)
        }
    }

    func testTransformObjectsUseTheirOwnReadouts() throws {
        let demo = try XCTUnwrap(Visualizer.interactive)
        let steps = demo.steps(for: 35)
        XCTAssertEqual(steps.map(\.object), [.sun, .peaks, .stars, .pines, .birds])
        let scene = Visualizer.Scene(steps: steps)
        for step in steps where step.object != .stars {
            XCTAssertEqual(scene[step.object], step.transform.progress)
        }
        XCTAssertEqual(scene[.stars].position, 0.8, accuracy: 1e-12)
        let start = Visualizer.Scene(steps: demo.steps(for: 0))
        XCTAssertEqual(start[.stars].position, 1.5)
        XCTAssertEqual(start[.pines].position, 0)
        XCTAssertEqual(start[.clouds], scene[.clouds])
    }

    func testSceneAtTheWrapBoundary() {
        let scene = Visualizer.Scene(window: ParallaxProgress(position: 1))
        XCTAssertEqual(Visualizer.Curve.allCases.map(\.object), [.clouds, .birds, .peaks, .pines, .stars])
        XCTAssertEqual(scene[.clouds].position, 0)
        XCTAssertEqual(scene[.birds].position, 1)
        XCTAssertEqual(scene[.sun].position, 1)
        XCTAssertEqual(scene[.peaks].position, 0)
        XCTAssertEqual(scene[.pines].position, 1)
        XCTAssertEqual(scene[.stars].position, 0)
    }

    private func layouts(at input: Double) throws -> (transforms: SunsetLayout, curves: SunsetLayout) {
        let demo = try XCTUnwrap(Visualizer.interactive)
        let steps = demo.steps(for: input)
        let camera = try XCTUnwrap(steps.first).transform.progress
        return (SunsetLayout(camera: camera, motion: .init(steps: steps)),
                SunsetLayout(camera: camera, motion: .init(window: camera.window(demo.window))))
    }

    func testPanKeepsDepthOrderAndNeverStallsOnEitherTab() throws {
        func positions(_ layout: SunsetLayout) -> [CGFloat] {
            [layout.sun.x, layout.cloudLayerX, layout.ridge, layout.flock.x, layout.hills, layout.trees]
        }
        var previous = positions(try layouts(at: 0).transforms)
        var previousInput = 0
        for input in Array(1...100) + (0..<100).reversed() {
            let pair = try layouts(at: Double(input))
            let current = positions(pair.transforms)
            XCTAssertEqual(current, positions(pair.curves), "Changing tabs at \(input) moved the camera")
            let direction: CGFloat = input > previousInput ? -1 : 1
            var fartherTravel: CGFloat = 0
            for (before, after) in zip(previous, current) {
                let distance = (after - before) * direction
                XCTAssertGreaterThan(distance, fartherTravel, "Lost depth order at \(input)")
                fartherTravel = distance
            }
            previous = current
            previousInput = input
        }
    }

    func testClampAndEaseHoldPineLightWhilePanningContinues() throws {
        let start = try layouts(at: 0)
        let quarter = try layouts(at: 25)
        let end = try layouts(at: 100)
        for (low, middle, high) in [(start.transforms, quarter.transforms, end.transforms),
                                    (start.curves, quarter.curves, end.curves)] {
            XCTAssertEqual(low.pineLight, middle.pineLight)
            XCTAssertGreaterThan(low.trees, middle.trees)
            XCTAssertGreaterThan(high.pineLight, middle.pineLight)
        }
        XCTAssertLessThan(start.transforms.peakLight, end.transforms.peakLight)
        XCTAssertGreaterThan(start.curves.peakLight, end.curves.peakLight)
    }

    func testOscillateDrivesThreeFullWingbeatsAcrossTheInput() throws {
        // Each quarter of a beat visits the top, middle, bottom and middle again.
        let heights: [CGFloat] = [5, 1, -3, 1]
        for quarter in 0...12 {
            let input = Double(quarter) * 100 / 12
            let layout = try layouts(at: input).transforms
            XCTAssertEqual(layout.wingLift, heights[quarter % 4], accuracy: 1e-10, "Input \(input)")
        }
    }

    func testStarsFadeAsTheSunRisesOnBothTabs() throws {
        for (input, focused, custom) in [
            (0.0, 1.0, 1.0), (25, 1, 1), (35, 0.8, 0.64),
            (50, 0.5, 0.25), (75, 0, 0), (100, 0, 0)
        ] {
            let pair = try layouts(at: input)
            XCTAssertEqual(pair.transforms.starOpacity, focused, accuracy: 1e-12)
            XCTAssertEqual(pair.curves.starOpacity, custom, accuracy: 1e-12)
        }
    }

    func testStarTrackMatchesTheSkyInBothDirections() throws {
        let demo = try XCTUnwrap(Visualizer.interactive)
        for input in Array(0...100) + (0..<100).reversed() {
            let pair = try layouts(at: Double(input))
            let window = ParallaxProgress(position: Double(input) / 100).window(demo.window)
            let brightness = Visualizer.Curve.custom.apply(to: window).position
            XCTAssertEqual(pair.curves.starOpacity, brightness, accuracy: 1e-12)
            XCTAssertEqual(pair.curves.starOpacity, pair.transforms.starOpacity * pair.transforms.starOpacity,
                           accuracy: 1e-12)
        }
    }

    func testMirrorTurnsTheWingsWhileTheSunKeepsRising() throws {
        var previous = try layouts(at: 0).curves.sun.y
        for input in 1...100 {
            let height = try layouts(at: Double(input)).curves.sun.y
            XCTAssertLessThan(height, previous)
            previous = height
        }
        for (input, lift) in [(0.0, 1.0), (25, 5), (50, 1), (75, -3), (100, 1)] {
            XCTAssertEqual(try layouts(at: input).curves.wingLift, CGFloat(lift))
        }
    }

    func testAdjacentCloudsMeetAtEachWrap() throws {
        for seam in [25.0, 75.0] {
            let before = try layouts(at: seam - 0.01).curves
            let after = try layouts(at: seam).curves
            XCTAssertEqual(after.cloud.x, after.cloudLayerX)
            XCTAssertEqual(before.cloud.x, after.cloud.x + SunsetLayout.cloudSpacing, accuracy: 0.05)
        }
        let transforms = try layouts(at: 50).transforms
        XCTAssertEqual(transforms.cloud.x, transforms.cloudLayerX)
    }

    @MainActor
    func testTracksShareOneScaleIncludingReverseOutsideTheWindow() {
        let centers = [-0.5, 0, 0.5, 1, 1.5].map { CurveTrack.center(for: $0, width: 236) }
        XCTAssertEqual(centers, [18, 68, 118, 168, 218])
        XCTAssertEqual(CurveTrack.center(for: 1.5, width: 20), 10)
        XCTAssertEqual(CurveTrack.center(for: -0.5, width: 0), 0)
    }

    func testObjectAnchorsAndLabelsStayOnScreenAcrossBothPanels() throws {
        let canvas = CGRect(x: 0, y: 0, width: 360, height: 200)
        // The 88 × 22 label and its outline must fit around the center.
        let labelBounds = canvas.insetBy(dx: 45, dy: 12)
        for input in 0...100 {
            let pair = try layouts(at: Double(input))
            for layout in [pair.transforms, pair.curves] {
                for object in SceneObject.allCases {
                    XCTAssertTrue(canvas.contains(layout.anchor(for: object)), "\(object) at \(input)")
                    XCTAssertTrue(labelBounds.contains(layout.labelCenter(for: object)), "\(object) at \(input)")
                }
            }
        }
    }

    func testRepeatedAndReversedInputsKeepTheSameRows() throws {
        let visualizer = try XCTUnwrap(Visualizer.interactive)
        let initial = visualizer.steps(for: 25)
        for input in [25.0, 75, 100, 0, 25] {
            let steps = visualizer.steps(for: input)
            XCTAssertEqual(steps.map(\.title), initial.map(\.title))
            if input == 25 {
                XCTAssertEqual(steps.map(\.readout), initial.map(\.readout))
            }
        }
    }

    func testInvalidRangeAndInput() throws {
        XCTAssertNil(Visualizer(range: 0...0))
        XCTAssertNil(Visualizer(range: 0...Double.infinity))
        let visualizer = try XCTUnwrap(Visualizer.interactive)
        for input in [Double.nan, .infinity, -.infinity] {
            XCTAssertTrue(visualizer.steps(for: input).isEmpty)
        }
        XCTAssertEqual(visualizer.steps(for: 35).count, 5)
    }

    @MainActor
    func testCursorFollowsTheLatestSampleWhenSpaceReturns() {
        let initial = ParallaxProgress(position: 0.25)
        let latest = ParallaxProgress(position: 0.75)
        XCTAssertEqual(TransformRow.cursorOffset(for: initial, width: 105), 25)
        for width in [CGFloat.nan, .infinity, 0, 4] {
            XCTAssertNil(TransformRow.cursorOffset(for: initial, width: width))
            XCTAssertNil(TransformRow.cursorOffset(for: latest, width: width))
        }
        XCTAssertEqual(TransformRow.cursorOffset(for: latest, width: 5), 0)
        XCTAssertEqual(TransformRow.cursorOffset(for: latest, width: 105), 75)
        XCTAssertEqual(TransformRow.cursorOffset(for: latest, width: 205), 150)
    }

    @MainActor
    func testCursorClampsOnlyForDisplay() throws {
        let visualizer = try XCTUnwrap(Visualizer.interactive)
        func focusProgress(_ input: Double) throws -> ParallaxProgress {
            let focus = visualizer.steps(for: input).first { $0.title == "Focus" }
            return try XCTUnwrap(focus).transform.progress
        }
        let low = try focusProgress(0)
        let high = try focusProgress(100)
        XCTAssertEqual(low.position, -0.5)
        XCTAssertEqual(high.position, 1.5)
        XCTAssertEqual(TransformRow.cursorOffset(for: low, width: 105), 0)
        XCTAssertEqual(TransformRow.cursorOffset(for: high, width: 105), 100)
        XCTAssertNil(TransformRow.cursorOffset(for: .init(position: .nan), width: 105))
    }

    @MainActor
    func testPreviewRootsLayOutInPortraitAndLandscape() {
        func check<Content: View>(_ content: Content) {
            let host = UIHostingController(rootView: content)
            for size in [CGSize(width: 375, height: 667), CGSize(width: 667, height: 375)] {
                host.view.frame = CGRect(origin: .zero, size: size)
                host.view.layoutIfNeeded()
                let fitting = host.sizeThatFits(in: size)
                XCTAssertEqual(fitting.width, size.width, accuracy: 1)
                XCTAssertEqual(fitting.height, size.height, accuracy: 1)
            }
        }
        check(VisualizerView())
        check(VisualizerView(fixedInput: 7))
        check(VisualizerView(panel: .curves))
        check(VisualizerView(fixedInput: 7, panel: .curves).environment(\.verticalSizeClass, .compact))
    }
}

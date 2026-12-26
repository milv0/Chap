import Foundation
import Testing

@testable import Chap

@Suite("Trackpad edge recognizer")
struct TrackpadEdgeRecognizerTests {
    private let bothEdges: Set<TrackpadEdge> = [.left, .right]
    private let idle: TimeInterval = 10

    private func recognizer(_ touchGuard: TrackpadTouchGuard = .standard) -> TrackpadEdgeRecognizer
    {
        TrackpadEdgeRecognizer(thresholds: .init(touchGuard: touchGuard))
    }

    private func frame(_ time: TimeInterval, _ touches: TrackpadTouch...) -> TrackpadFrame {
        TrackpadFrame(timestamp: time, touches: touches)
    }

    /// 한 손가락을 같은 x에서 y 목록대로 움직이며 나온 사건을 모은다. 마지막에 손을 뗀다.
    private func slide(
        _ recognizer: inout TrackpadEdgeRecognizer, x: Double, ys: [Double],
        step: TimeInterval = 0.02, sinceKey: TimeInterval = 10,
        edges: Set<TrackpadEdge> = [.left, .right], optionHeld: Bool = false
    ) -> [TrackpadEdgeEvent] {
        var events: [TrackpadEdgeEvent] = []
        for (index, y) in ys.enumerated() {
            events += recognizer.handle(
                frame(Double(index) * step, TrackpadTouch(id: 1, x: x, y: y)),
                secondsSinceKeyPress: sinceKey, edges: edges, isOptionHeld: optionHeld)
        }
        events += recognizer.handle(
            frame(Double(ys.count) * step), secondsSinceKeyPress: sinceKey, edges: edges)
        return events
    }

    @Test("a slide that starts at the left edge begins, moves, and ends")
    func leftEdgeSlideIsRecognized() {
        var sut = recognizer()

        let events = slide(&sut, x: 0.004, ys: [0.40, 0.42, 0.45, 0.50])

        #expect(events.first == .began(.left))
        #expect(
            events.contains {
                if case .moved(.left, let dy) = $0 { return dy > 0 } else { return false }
            })
        #expect(events.last == .ended(.left))
    }

    @Test("a slide down the right edge reports downward movement")
    func rightEdgeSlideDownMovesNegative() {
        var sut = recognizer()

        let events = slide(&sut, x: 0.996, ys: [0.60, 0.57, 0.53, 0.50])

        #expect(events.first == .began(.right))
        let deltas = events.compactMap { event -> Double? in
            if case .moved(_, let dy) = event { return dy }
            return nil
        }
        #expect(!deltas.isEmpty)
        #expect(deltas.allSatisfy { $0 < 0 })
    }

    @Test("a touch that starts in the middle never begins, even if it reaches an edge")
    func interiorTouchIsIgnored() {
        var sut = recognizer()
        var events: [TrackpadEdgeEvent] = []
        for (index, x) in [0.5, 0.2, 0.01, 0.003, 0.003].enumerated() {
            events += sut.handle(
                frame(
                    Double(index) * 0.02, TrackpadTouch(id: 7, x: x, y: 0.4 + Double(index) * 0.03)),
                secondsSinceKeyPress: idle, edges: bothEdges)
        }

        #expect(events.isEmpty)
    }

    @Test("a touch right after typing is ignored")
    func touchWhileTypingIsIgnored() {
        var sut = recognizer()

        let events = slide(&sut, x: 0.004, ys: [0.40, 0.45, 0.50], sinceKey: 0.1)

        #expect(events.isEmpty)
    }

    @Test("an edge with no job does not begin")
    func edgeWithoutActionIsIgnored() {
        var sut = recognizer()

        let events = slide(&sut, x: 0.004, ys: [0.40, 0.45, 0.50], edges: [.right])

        #expect(events.isEmpty)
    }

    @Test("a second finger ends the slide and nothing restarts until both lift")
    func secondFingerEndsTheSlide() {
        var sut = recognizer()
        _ = sut.handle(
            frame(0, TrackpadTouch(id: 1, x: 0.004, y: 0.40)), secondsSinceKeyPress: idle,
            edges: bothEdges)
        let began = sut.handle(
            frame(0.02, TrackpadTouch(id: 1, x: 0.004, y: 0.45)), secondsSinceKeyPress: idle,
            edges: bothEdges)

        let twoFingers = sut.handle(
            frame(
                0.04, TrackpadTouch(id: 1, x: 0.004, y: 0.46), TrackpadTouch(id: 2, x: 0.5, y: 0.5)),
            secondsSinceKeyPress: idle, edges: bothEdges)
        let firstStillDown = sut.handle(
            frame(0.06, TrackpadTouch(id: 1, x: 0.004, y: 0.50)), secondsSinceKeyPress: idle,
            edges: bothEdges)

        #expect(began == [.began(.left)])
        #expect(twoFingers == [.ended(.left)])
        #expect(firstStillDown.isEmpty)
    }

    @Test("a horizontal swipe from the edge is rejected before it begins")
    func horizontalSwipeIsRejected() {
        var sut = recognizer()
        var events: [TrackpadEdgeEvent] = []
        for (index, x) in [0.004, 0.03, 0.08, 0.15].enumerated() {
            events += sut.handle(
                frame(
                    Double(index) * 0.02, TrackpadTouch(id: 1, x: x, y: 0.40 + Double(index) * 0.01)
                ),
                secondsSinceKeyPress: idle, edges: bothEdges)
        }

        #expect(events.isEmpty)
    }

    @Test("resting at the edge too long before moving is rejected")
    func slowStartTimesOut() {
        var sut = recognizer()

        let events = slide(&sut, x: 0.004, ys: [0.40, 0.40, 0.40, 0.45, 0.50], step: 0.2)

        #expect(events.isEmpty)
    }

    @Test("jiggling up and down at the edge is not a slide")
    func jiggleIsRejected() {
        var sut = recognizer()

        let events = slide(&sut, x: 0.004, ys: [0.40, 0.415, 0.40, 0.415, 0.40, 0.415, 0.425])

        #expect(events.isEmpty)
    }

    @Test("Strong guard needs a touch closer to the edge than Light does")
    func strongGuardHasNarrowerStrip() {
        var strong = recognizer(.strong)
        var light = recognizer(.light)

        let strongEvents = slide(&strong, x: 0.015, ys: [0.40, 0.45, 0.50])
        let lightEvents = slide(&light, x: 0.015, ys: [0.40, 0.45, 0.50])

        #expect(strongEvents.isEmpty)
        #expect(lightEvents.first == .began(.left))
    }

    @Test(
        "a slide may start only inside the chosen area",
        arguments: [
            (TrackpadEdgeZone.upperHalf, 0.70, true),
            (TrackpadEdgeZone.upperHalf, 0.30, false),
            (TrackpadEdgeZone.lowerHalf, 0.30, true),
            (TrackpadEdgeZone.lowerHalf, 0.70, false),
            (TrackpadEdgeZone.full, 0.50, true),
            (TrackpadEdgeZone.full, 0.05, true),
            (TrackpadEdgeZone.full, 0.95, true),
        ])
    func zoneLimitsWhereSlidesStart(zone: TrackpadEdgeZone, startY: Double, begins: Bool) {
        var sut = TrackpadEdgeRecognizer(thresholds: .init(touchGuard: .standard, zone: zone))
        let direction: Double = startY > 0.5 ? -1 : 1

        let events = slide(
            &sut, x: 0.004, ys: [startY, startY + 0.03 * direction, startY + 0.06 * direction])

        #expect((events.first == .began(.left)) == begins)
    }

    @Test("Hold ⌥ starts a slide only while Option is down")
    func holdingOptionIsRequired() {
        let thresholds = TrackpadEdgeRecognizer.Thresholds(
            touchGuard: .standard, requiresOption: true)
        var withoutOption = TrackpadEdgeRecognizer(thresholds: thresholds)
        var withOption = TrackpadEdgeRecognizer(thresholds: thresholds)

        let ignored = slide(&withoutOption, x: 0.004, ys: [0.40, 0.45, 0.50])
        let started = slide(&withOption, x: 0.004, ys: [0.40, 0.45, 0.50], optionHeld: true)

        #expect(ignored.isEmpty)
        #expect(started.first == .began(.left))
    }

    @Test("letting go of ⌥ mid-slide keeps the slide going")
    func releasingOptionKeepsSlide() {
        var sut = TrackpadEdgeRecognizer(
            thresholds: .init(touchGuard: .standard, requiresOption: true))
        let edges: Set<TrackpadEdge> = [.left]
        _ = sut.handle(
            frame(0, TrackpadTouch(id: 1, x: 0.004, y: 0.40)), secondsSinceKeyPress: idle,
            edges: edges, isOptionHeld: true)
        let began = sut.handle(
            frame(0.02, TrackpadTouch(id: 1, x: 0.004, y: 0.45)), secondsSinceKeyPress: idle,
            edges: edges, isOptionHeld: true)

        let moved = sut.handle(
            frame(0.04, TrackpadTouch(id: 1, x: 0.004, y: 0.50)), secondsSinceKeyPress: idle,
            edges: edges, isOptionHeld: false)

        #expect(began == [.began(.left)])
        #expect(moved.count == 1)
    }

    @Test("reset ends an active slide")
    func resetEndsActiveSlide() {
        var sut = recognizer()
        _ = sut.handle(
            frame(0, TrackpadTouch(id: 1, x: 0.004, y: 0.40)), secondsSinceKeyPress: idle,
            edges: bothEdges)
        _ = sut.handle(
            frame(0.02, TrackpadTouch(id: 1, x: 0.004, y: 0.45)), secondsSinceKeyPress: idle,
            edges: bothEdges)

        #expect(sut.reset() == [.ended(.left)])
        #expect(sut.reset().isEmpty)
    }
}

@Suite("Trackpad edge level")
struct TrackpadEdgeLevelTests {
    @Test("moving starts from the current value instead of jumping")
    func movesRelativeToStart() {
        var level = TrackpadEdgeLevel(startValue: 0.5, speed: .standard)

        level.move(by: 0.1)

        #expect(abs(level.value - 0.6) < 1e-9)
    }

    @Test("the value stays between 0 and 1")
    func clampsToRange() {
        var level = TrackpadEdgeLevel(startValue: 0.9, speed: .fast)

        level.move(by: 0.5)
        let high = level.value
        level.move(by: -5)

        #expect(high == 1)
        #expect(level.value == 0)
    }

    @Test("Precise moves less than Fast for the same slide")
    func speedScalesMovement() {
        var precise = TrackpadEdgeLevel(startValue: 0.5, speed: .precise)
        var fast = TrackpadEdgeLevel(startValue: 0.5, speed: .fast)

        precise.move(by: 0.1)
        fast.move(by: 0.1)

        #expect(precise.value < fast.value)
    }

    @Test(
        "a haptic tick plays when a tenth is crossed or an end is reached",
        arguments: [
            (0.55, 0.03, false),
            (0.58, 0.04, true),
            (0.95, 0.2, true),
            (1.0, 0.1, false),
        ])
    func detentTicks(start: Double, delta: Double, ticks: Bool) {
        var level = TrackpadEdgeLevel(startValue: start, speed: .standard)

        #expect(level.move(by: delta) == ticks)
    }

    @Test(
        "tiny changes are skipped but the first touch of an end is written",
        arguments: [
            (0.5, nil as Double?, true),
            (0.5010, 0.5000, false),
            (0.5030, 0.5000, true),
            (1.0, 0.9995, true),
            (1.0, 1.0, false),
            (0.0, 0.0010, true),
        ])
    func writeThrottle(value: Double, lastWritten: Double?, writes: Bool) {
        #expect(TrackpadEdgeLevel.needsWrite(value, lastWritten: lastWritten) == writes)
    }

    @Test("a broken starting value reads as zero")
    func nonFiniteStartIsZero() {
        #expect(TrackpadEdgeLevel(startValue: .nan, speed: .standard).value == 0)
    }
}

@Suite("Trackpad edge settings")
struct TrackpadEdgeSettingsTests {
    private func decodeConfig(_ json: String) throws -> Config {
        try JSONDecoder().decode(Config.self, from: Data(json.utf8))
    }

    @Test("off by default with brightness on the left and volume on the right")
    func defaultsAreOff() throws {
        let config = try decodeConfig(#"{"sites": []}"#)

        #expect(config.trackpadEdges == .default)
        #expect(config.trackpadEdges.isEnabled == false)
        #expect(config.trackpadEdges.leftEdge == .brightness)
        #expect(config.trackpadEdges.rightEdge == .volume)
        #expect(config.trackpadEdges.zone == .full)
        #expect(config.trackpadEdges.zone == .full)
        #expect(config.trackpadEdges.activeEdges.isEmpty)
    }

    @Test("an unknown value falls back to its default without losing the others")
    func unknownValuesFallBack() throws {
        let config = try decodeConfig(
            #"{"trackpadEdges": {"enabled": true, "leftEdge": "zoom", "speed": "warp", "haptics": false}, "sites": []}"#
        )

        #expect(config.trackpadEdges.isEnabled)
        #expect(config.trackpadEdges.leftEdge == .brightness)
        #expect(config.trackpadEdges.speed == .standard)
        #expect(config.trackpadEdges.playsHaptics == false)
    }

    @Test(
        "the activation mode reads from its key, or from the old enabled switch",
        arguments: [
            (#"{"activation": "holdingOption"}"#, TrackpadEdgeActivation.holdingOption),
            (#"{"activation": "always"}"#, .always),
            (#"{"enabled": true}"#, .always),
            (#"{"enabled": false}"#, .off),
            (#"{"activation": "sometimes"}"#, .off),
        ])
    func activationDecodes(json: String, expected: TrackpadEdgeActivation) throws {
        let config = try decodeConfig(#"{"trackpadEdges": "# + json + #", "sites": []}"#)

        #expect(config.trackpadEdges.activation == expected)
    }

    @Test("a wrong type for the whole object reads as defaults")
    func wrongTypeReadsAsDefaults() throws {
        let config = try decodeConfig(#"{"trackpadEdges": "on", "sites": []}"#)

        #expect(config.trackpadEdges == .default)
    }

    @Test("settings round-trip through the config file")
    func roundTrips() throws {
        var original = Config(sites: [])
        original.trackpadEdges = TrackpadEdgeSettings(
            activation: .holdingOption, leftEdge: .off, rightEdge: .brightness, speed: .fast,
            touchGuard: .strong, showsHUD: false, playsHaptics: false)

        let decoded = try JSONDecoder().decode(Config.self, from: JSONEncoder().encode(original))

        #expect(decoded.trackpadEdges == original.trackpadEdges)
        #expect(decoded.trackpadEdges.activeEdges == [.right])
    }

    @Test("changing trackpad settings marks Settings as changed")
    func viewModelTracksChanges() {
        let vm = SettingsViewModel(sites: [])

        vm.trackpadEdges.activation = .always

        #expect(vm.hasChanges)
        #expect(vm.globalsConfig.trackpadEdges.isEnabled)
    }
}

@Suite("Trackpad contact layout")
struct TrackpadContactLayoutTests {
    /// 96바이트 칸 배열을 만들어 id·상태·x·y만 채운다.
    private func contacts(_ items: [(id: Int32, state: Int32, x: Float, y: Float)]) -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: items.count * TrackpadContactLayout.stride)
        for (index, item) in items.enumerated() {
            let base = index * TrackpadContactLayout.stride
            bytes.withUnsafeMutableBytes { raw in
                raw.storeBytes(of: item.id, toByteOffset: base + 16, as: Int32.self)
                raw.storeBytes(of: item.state, toByteOffset: base + 20, as: Int32.self)
                raw.storeBytes(of: item.x, toByteOffset: base + 32, as: Float.self)
                raw.storeBytes(of: item.y, toByteOffset: base + 36, as: Float.self)
            }
        }
        return bytes
    }

    @Test("reads id and position of touching fingers only")
    func readsTouchingFingers() {
        let bytes = contacts([(4, 4, 0.01, 0.5), (9, 7, 0.8, 0.2)])

        let touches = bytes.withUnsafeBytes { TrackpadContactLayout.touches(in: $0, count: 2) }

        #expect(touches == [TrackpadTouch(id: 4, x: Double(Float(0.01)), y: 0.5)])
    }

    @Test("a frame with impossible coordinates is dropped, not read as a lift")
    func dropsImplausibleFrame() {
        let bytes = contacts([(1, 4, 37.5, 0.5)])

        let touches = bytes.withUnsafeBytes { TrackpadContactLayout.touches(in: $0, count: 1) }

        #expect(touches == nil)
    }

    @Test("a count larger than the buffer is dropped, not read as a lift")
    func shortBufferIsDropped() {
        let bytes = contacts([(1, 4, 0.5, 0.5)])

        let touches = bytes.withUnsafeBytes { TrackpadContactLayout.touches(in: $0, count: 3) }

        #expect(touches == nil)
    }

    @Test("a finger that lifted and lingers no longer counts as touching")
    func lingeringFingerIsDropped() {
        let bytes = contacts([(2, 6, 0.5, 0.5), (3, 5, 0.01, 0.4)])

        let touches = bytes.withUnsafeBytes { TrackpadContactLayout.touches(in: $0, count: 2) }

        #expect(touches == [TrackpadTouch(id: 3, x: Double(Float(0.01)), y: Double(Float(0.4)))])
    }

    @Test("a frame with no fingers is an empty list, which means every finger lifted")
    func emptyFrameIsALift() {
        let touches = [UInt8]().withUnsafeBytes { TrackpadContactLayout.touches(in: $0, count: 0) }

        #expect(touches == [])
    }
}

import Foundation
import Testing

@testable import Chap

@Suite("Notch activity queue")
struct NotchActivityQueueTests {
    private let start = Date(timeIntervalSince1970: 1_000)
    private let screenshot = NotchActivity.screenshot(URL(fileURLWithPath: "/tmp/a.png"))
    private let download = NotchActivity.download(URL(fileURLWithPath: "/tmp/b.zip"))
    private let plugged = NotchActivity.power(
        PowerState(isPluggedIn: true, isCharging: true, percent: 50))

    @Test("the first activity shows right away and ends after its duration")
    func firstActivityShows() {
        var queue = NotchActivityQueue()

        let changed = queue.push(screenshot, now: start)

        #expect(changed)
        #expect(queue.current == screenshot)
        #expect(queue.currentEnds == start.addingTimeInterval(screenshot.duration))
    }

    @Test("a second activity waits its turn, then shows")
    func activitiesTakeTurns() {
        var queue = NotchActivityQueue()
        queue.push(screenshot, now: start)

        let changedOnPush = queue.push(download, now: start)
        let tooEarly = queue.advance(now: start.addingTimeInterval(1))
        let later = start.addingTimeInterval(screenshot.duration)
        let changedOnAdvance = queue.advance(now: later)

        #expect(changedOnPush == false)
        #expect(tooEarly == false)
        #expect(changedOnAdvance)
        #expect(queue.current == download)
    }

    @Test("volume or brightness shows at once and the interrupted activity comes back after")
    func levelInterruptsAndResumes() {
        var queue = NotchActivityQueue()
        queue.push(screenshot, now: start)

        queue.push(.level(.volume, value: 0.4), now: start)
        queue.push(.level(.volume, value: 0.5), now: start)
        let level = queue.current
        queue.advance(now: start.addingTimeInterval(1))

        #expect(level == .level(.volume, value: 0.5))
        #expect(queue.current == screenshot)
    }

    @Test("only the latest of the same kind waits")
    func sameKindReplacesPending() {
        var queue = NotchActivityQueue()
        queue.push(screenshot, now: start)
        let unplugged = NotchActivity.power(
            PowerState(isPluggedIn: false, isCharging: false, percent: 50))

        queue.push(plugged, now: start)
        queue.push(unplugged, now: start)

        #expect(queue.pending == [unplugged])
    }

    @Test("the waiting line stays short")
    func pendingIsCapped() {
        var queue = NotchActivityQueue()
        queue.push(.level(.brightness, value: 0.2), now: start)
        for index in 0..<5 {
            queue.push(.screenshot(URL(fileURLWithPath: "/tmp/\(index).png")), now: start)
            queue.push(.download(URL(fileURLWithPath: "/tmp/\(index).zip")), now: start)
            queue.push(plugged, now: start)
        }

        #expect(queue.pending.count <= NotchActivityQueue.maximumPending)
    }

    @Test("clearing empties everything")
    func clearEmpties() {
        var queue = NotchActivityQueue()
        queue.push(screenshot, now: start)
        queue.push(download, now: start)

        queue.clear()

        #expect(queue.current == nil)
        #expect(queue.pending.isEmpty)
        #expect(queue.advance(now: start.addingTimeInterval(60)) == false)
    }
}

@Suite("Power state")
struct PowerStateTests {
    private func state(_ plugged: Bool, charging: Bool = false, _ percent: Int? = 60) -> PowerState
    {
        PowerState(isPluggedIn: plugged, isCharging: charging, percent: percent)
    }

    @Test("plugging in or unplugging is worth showing")
    func plugChangesShow() {
        #expect(PowerState.isWorthShowing(from: state(false), to: state(true, charging: true)))
        #expect(PowerState.isWorthShowing(from: state(true), to: state(false)))
    }

    @Test("battery percent changes, the first reading, and Macs without a battery are not")
    func otherChangesDoNotShow() {
        #expect(!PowerState.isWorthShowing(from: state(true, 60), to: state(true, 61)))
        #expect(!PowerState.isWorthShowing(from: nil, to: state(true)))
        #expect(!PowerState.isWorthShowing(from: state(false, nil), to: state(true, nil)))
    }

    @Test(
        "the label says what is happening",
        arguments: [
            (true, true, 82, "Charging · 82%"),
            (true, false, 100, "Charged · 100%"),
            (false, false, 64, "On Battery · 64%"),
        ])
    func labels(plugged: Bool, charging: Bool, percent: Int, label: String) {
        #expect(
            PowerState(isPluggedIn: plugged, isCharging: charging, percent: percent).label == label)
    }

    @Test("percent stays between 0 and 100")
    func percentIsClamped() {
        #expect(PowerState(isPluggedIn: true, isCharging: true, percent: 140).percent == 100)
    }
}

@Suite("Notch activity settings")
struct NotchActivitySettingsTests {
    @Test("everything is on by default")
    func defaultsOn() throws {
        let config = try JSONDecoder().decode(Config.self, from: Data(#"{"sites": []}"#.utf8))

        #expect(config.notchActivities == NotchActivitySettings())
        #expect(config.notchActivities.power)
    }

    @Test("a wrong value keeps the others")
    func wrongValueFallsBack() throws {
        let json = #"{"notchActivities": {"power": "yes", "downloads": false}, "sites": []}"#

        let config = try JSONDecoder().decode(Config.self, from: Data(json.utf8))

        #expect(config.notchActivities.power)
        #expect(config.notchActivities.screenshots)
        #expect(config.notchActivities.downloads == false)
    }

    @Test("settings round-trip")
    func roundTrips() throws {
        var original = Config(sites: [])
        original.notchActivities = NotchActivitySettings(
            power: false, screenshots: true, downloads: false)

        let decoded = try JSONDecoder().decode(Config.self, from: JSONEncoder().encode(original))

        #expect(decoded.notchActivities == original.notchActivities)
    }
}

@Suite("Notch activity hover")
struct NotchActivityHoverTests {
    private let start = Date(timeIntervalSince1970: 1_000)

    @Test("hovering keeps an activity up until later, but never shortens it")
    func extendCurrent() {
        var queue = NotchActivityQueue()
        queue.push(.download(URL(fileURLWithPath: "/tmp/a.zip")), now: start)

        queue.extendCurrent(until: start.addingTimeInterval(10))
        let extended = queue.currentEnds
        queue.extendCurrent(until: start.addingTimeInterval(1))

        #expect(extended == start.addingTimeInterval(10))
        #expect(queue.currentEnds == start.addingTimeInterval(10))
    }

    @Test("extending with nothing showing does nothing")
    func extendEmpty() {
        var queue = NotchActivityQueue()

        queue.extendCurrent(until: start)

        #expect(queue.current == nil)
        #expect(queue.currentEnds == nil)
    }

}

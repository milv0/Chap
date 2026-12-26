import Foundation
import Testing

@testable import Chap

@Suite("Text inspector")
struct TextInspectorTests {
    private let seoul = TimeZone(identifier: "Asia/Seoul")!
    private let utc = TimeZone(identifier: "UTC")!

    private func inspect(_ text: String) -> [TextInspector.Inspection] {
        TextInspector.inspect(text, timeZones: [seoul, utc])
    }

    private func kinds(_ text: String) -> [TextInspector.Kind] {
        inspect(text).map(\.kind)
    }

    private func value(_ text: String, _ label: String) -> String? {
        inspect(text).first?.conversions.first { $0.label == label }?.value
    }

    @Test("an empty or blank input has no results")
    func emptyInput() {
        #expect(inspect("  \n").isEmpty)
    }

    @Test("text that is neither a time nor JSON has no results")
    func otherTextHasNoResults() {
        #expect(inspect("hello world").isEmpty)
        #expect(inspect("7JWI64WVIENoYXA=").isEmpty)
        #expect(inspect("user_profile_id").isEmpty)
    }

    @Test("a UTC time shows in each chosen time zone and as Unix seconds")
    func utcTime() {
        #expect(kinds("2026-12-26T05:00:00Z").first == .time)
        #expect(value("2026-12-26T05:00:00Z", "KST") == "2026-12-26 14:00:00")
        #expect(value("2026-12-26T05:00:00Z", "UTC") == "2026-12-26 05:00:00")
        #expect(value("2026-12-26T05:00:00Z", "Unix") == "1798261200")
    }

    @Test(
        "common time formats are read",
        arguments: [
            "2026-12-26T14:00:00+09:00", "2026-12-26 05:00:00 UTC", "Sat, 26 Dec 2026 05:00:00 GMT",
            "2026-12-26T05:00:00.000Z",
        ])
    func timeFormats(text: String) {
        #expect(value(text, "Unix") == "1798261200")
    }

    @Test(
        "loosely written times are read however the numbers are spaced",
        arguments: [
            ("2026 1226 05:00", "1798261200"),
            ("20261226 0500", "1798261200"),
            ("2026.12.26 5:00", "1798261200"),
            ("202612260500", "1798261200"),
            ("2026 12 26 05 00 00", "1798261200"),
            ("2026/12/26 14:00 KST", "1798261200"),
            ("2026-12-26 14:00 +0900", "1798261200"),
            ("2026-12-26 5pm", "1798304400"),
            ("2026년 12월 26일 5시", "1798261200"),
        ])
    func looseTimes(text: String, unix: String) {
        #expect(kinds(text).first == .time)
        #expect(value(text, "Unix") == unix)
    }

    @Test("numbers that only look a little like dates are not times")
    func looseTimeRejects() {
        #expect(!kinds("1798261200").contains(.time))
        #expect(!kinds("2026 1340").contains(.time))
        #expect(!kinds("2026").contains(.time))
    }

    @Test("a time without a zone is read as UTC, and says so")
    func timeWithoutZone() {
        let conversions = inspect("2026-12-26 05:00:00").first?.conversions ?? []

        #expect(conversions.first?.label == "Zone")
        #expect(conversions.contains(.init("KST", "2026-12-26 14:00:00")))
    }

    @Test("Unix seconds and milliseconds become dates")
    func unixTime() {
        #expect(kinds("1798261200").first == .unixTime)
        #expect(value("1798261200", "KST") == "2026-12-26 14:00:00")
        #expect(value("1798261200000", "ISO") == "2026-12-26T05:00:00Z")
        #expect(value("1798261200000", "Sec") == "1798261200")
    }

    @Test("numbers outside 2000–2100 or with the wrong length are not Unix time")
    func notUnixTime() {
        #expect(!kinds("12345").contains(.unixTime))
        #expect(!kinds("9999999999").contains(.unixTime))
    }

    @Test("JSON objects are pretty-printed and minified")
    func json() {
        #expect(kinds(#"{"b":1,"a":2}"#).first == .json)
        #expect(value(#"{"b":1,"a":2}"#, "Compact") == #"{"a":2,"b":1}"#)
        #expect(value(#"{"b":1}"#, "Pretty") == "{\n  \"b\" : 1\n}")
    }

    @Test("time zone labels read like KST (Seoul), and UTC stays UTC")
    func zoneLabels() {
        #expect(TextInspector.zoneLabel(seoul) == "KST")
        #expect(TextInspector.zoneLabel(seoul, includesCity: true) == "KST (Seoul)")
        #expect(TextInspector.zoneLabel(utc) == "UTC")
    }
}

@Suite("Text Tools time zones")
struct TextToolsTimeZonesTests {
    @Test("unknown zones and repeats are dropped, and at most four are kept")
    func normalized() {
        let ids = [
            "UTC", "Asia/Seoul", "Mars/Olympus", "UTC", "Europe/London", "America/New_York",
            "Asia/Tokyo",
        ]

        #expect(
            TextToolsTimeZones.normalized(ids)
                == ["UTC", "Asia/Seoul", "Europe/London", "America/New_York"])
    }

    @Test("a missing setting uses this Mac's zone and UTC; a saved list round-trips")
    func configDecodes() throws {
        let missing = try JSONDecoder().decode(Config.self, from: Data(#"{"sites": []}"#.utf8))
        var saved = Config(sites: [])
        saved.textToolsTimeZones = ["America/Los_Angeles", "Asia/Seoul"]

        let again = try JSONDecoder().decode(Config.self, from: JSONEncoder().encode(saved))

        #expect(missing.textToolsTimeZones == TextToolsTimeZones.defaultIdentifiers)
        #expect(again.textToolsTimeZones == ["America/Los_Angeles", "Asia/Seoul"])
    }

    @Test("an older config without Text Tools still decodes, and the widget round-trips")
    func widgetDecodes() throws {
        let json = #"{"notchWidgets": ["screenshots","downloads","textTools","todo"], "sites": []}"#

        let config = try JSONDecoder().decode(Config.self, from: Data(json.utf8))
        let again = try JSONDecoder().decode(Config.self, from: JSONEncoder().encode(config))

        #expect(config.notchWidgets.contains(.textTools))
        #expect(again.notchWidgets == config.notchWidgets)
    }
}

import Foundation
import Testing

@testable import Chap

@Suite("Site Model")
struct SiteModelTests {
    @Test func roundTripsIdentically() throws {
        let original = Site(
            name: "Test", url: "https://example.com", width: 400, height: 200,
            reuseExistingWindow: true)

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Site.self, from: data)

        #expect(decoded == original)
    }

    @Test("defaults URL window reuse to false when key is missing")
    func defaultsReuseExistingWindow() throws {
        let json =
            #"{"name":"GitHub","url":"https://github.com","width":800,"height":600}"#

        let site = try JSONDecoder().decode(Site.self, from: Data(json.utf8))

        #expect(!site.reuseExistingWindow)
    }

    @Test("round-trips URL window reuse")
    func roundTripsReuseExistingWindow() throws {
        let original = Site(
            name: "GitHub", url: "https://github.com", width: 800, height: 600,
            reuseExistingWindow: true)

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Site.self, from: data)
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]

        #expect(decoded.reuseExistingWindow)
        #expect(decoded == original)
        #expect(json?["reuseExistingWindow"] as? Bool == true)
    }

    @Test func decodesAllFields() throws {
        let json =
            #"{"name":"GitHub","url":"https://github.com","width":800,"height":600,"x":100,"y":100}"#
        let site = try JSONDecoder().decode(Site.self, from: Data(json.utf8))

        #expect(site.name == "GitHub")
        #expect(site.url == "https://github.com")
        #expect(site.width == 800)
        #expect(site.height == 600)
        #expect(site.displayName == nil)
        #expect(site.windowSizePreset == nil)
    }

    @Test func decodesWithDisplayName() throws {
        let json =
            #"{"name":"Work","url":"https://work.com","width":800,"height":600,"displayName":"Built-in Retina Display"}"#
        let site = try JSONDecoder().decode(Site.self, from: Data(json.utf8))

        #expect(site.displayName == "Built-in Retina Display")
    }

    @Test func roundTripsWindowSizePreset() throws {
        let original = Site(
            name: "Work", url: "https://work.com", width: 1200, height: 750,
            windowSizePreset: WindowSizePresets.standard.id)

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Site.self, from: data)

        #expect(decoded.windowSizePreset == WindowSizePresets.standard.id)
        #expect(decoded == original)
    }

    @Test func roundTripsFollowCursorDisplaySizeOverrides() throws {
        let original = Site(
            name: "Work", url: "https://work.com", width: 1200, height: 750,
            windowSizePreset: WindowSizePresets.standard.id,
            displaySizeOverrides: [
                DisplaySizeOverride(
                    displayName: "Built-in Retina Display",
                    displayIdentifier: "BUILTIN-UUID",
                    windowSizePreset: WindowSizePresets.max.id,
                    width: 1300,
                    height: 800)
            ])

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Site.self, from: data)

        #expect(decoded.displaySizeOverrides.count == 1)
        #expect(decoded.displaySizeOverrides[0].displayIdentifier == "BUILTIN-UUID")
        #expect(decoded.displaySizeOverrides[0].windowSizePreset == WindowSizePresets.max.id)
        #expect(decoded == original)
    }
}

@Suite("Config Model")
struct ConfigModelTests {
    @Test("defaults showGuideWindow to true when key is missing")
    func defaultsShowGuideWindow() throws {
        let json = #"{"sites":[]}"#
        let config = try JSONDecoder().decode(Config.self, from: Data(json.utf8))

        #expect(config.showGuideWindow == true)
    }

    @Test("ignores legacy runInBackground key without error")
    func ignoresLegacyRunInBackground() throws {
        let json = #"{"runInBackground":false,"sites":[]}"#
        let config = try JSONDecoder().decode(Config.self, from: Data(json.utf8))

        #expect(config.sites.isEmpty)
    }

    @Test("defaults optionShortcutsEnabled to true when key is missing")
    func defaultsOptionShortcutsEnabled() throws {
        let config = try JSONDecoder().decode(
            Config.self, from: Data(#"{"sites":[]}"#.utf8))

        #expect(config.optionShortcutsEnabled)
    }

    @Test func decodesMultipleSites() throws {
        let json =
            #"{"sites":[{"name":"A","url":"https://a.com","width":100,"height":100,"x":0,"y":0},{"name":"B","url":"https://b.com","width":200,"height":200,"x":10,"y":10}]}"#
        let config = try JSONDecoder().decode(Config.self, from: Data(json.utf8))

        #expect(config.sites.count == 2)
        #expect(config.sites[0].name == "A")
        #expect(config.sites[1].name == "B")
    }

    @Test func roundTripsWithAllFields() throws {
        let original = Config(
            showGuideWindow: false,
            launchAtLogin: true,
            optionShortcutsEnabled: false,
            statusBarIcon: .lightning,
            sites: [Site(name: "X", url: "https://x.com", width: 500, height: 300)]
        )

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Config.self, from: data)

        #expect(decoded.showGuideWindow == original.showGuideWindow)
        #expect(decoded.launchAtLogin == original.launchAtLogin)
        #expect(decoded.optionShortcutsEnabled == original.optionShortcutsEnabled)
        #expect(decoded.statusBarIcon == original.statusBarIcon)
        #expect(decoded.sites == original.sites)
    }
}

@Suite("StatusBarIconChoice")
struct StatusBarIconChoiceTests {
    @Test("a missing icon key defaults to the seal")
    func defaultsToSealWhenKeyIsMissing() throws {
        let json = #"{"sites":[]}"#
        let config = try JSONDecoder().decode(Config.self, from: Data(json.utf8))

        #expect(config.statusBarIcon == .seal)
    }

    @Test func decodesLightningChoice() throws {
        let json = #"{"statusBarIcon":"lightning","sites":[]}"#
        let config = try JSONDecoder().decode(Config.self, from: Data(json.utf8))

        #expect(config.statusBarIcon == .lightning)
    }

    @Test func decodesSealChoice() throws {
        let json = #"{"statusBarIcon":"seal","sites":[]}"#
        let config = try JSONDecoder().decode(Config.self, from: Data(json.utf8))

        #expect(config.statusBarIcon == .seal)
    }

    @Test("the retired default icon becomes the seal")
    func retiredDefaultChoiceBecomesSeal() throws {
        let json = #"{"statusBarIcon":"default","sites":[]}"#
        let config = try JSONDecoder().decode(Config.self, from: Data(json.utf8))

        #expect(config.statusBarIcon == .seal)
    }

    @Test("Settings offers the seal first, then lightning")
    func choicesAreSealThenLightning() {
        #expect(StatusBarIconChoice.allCases == [.seal, .lightning])
    }

    @Test func roundTripsLightningChoice() throws {
        let original = Config(
            statusBarIcon: .lightning,
            sites: [Site(name: "A", url: "https://a.com", width: 800, height: 600)])

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Config.self, from: data)

        #expect(decoded.statusBarIcon == .lightning)
    }

    @Test func roundTripsSealChoice() throws {
        let original = Config(
            statusBarIcon: .seal,
            sites: [])

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Config.self, from: data)

        #expect(decoded.statusBarIcon == .seal)
    }

    @Test func encodesStatusBarIconField() throws {
        let config = Config(statusBarIcon: .lightning, sites: [])

        let data = try JSONEncoder().encode(config)
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]

        #expect(json?["statusBarIcon"] as? String == "lightning")
    }
}

@Suite("LaunchType")
struct LaunchTypeTests {
    @Test func defaultsToURLWhenMissing() throws {
        let json = #"{"name":"Old","url":"https://old.com","width":800,"height":600,"x":0,"y":0}"#
        let site = try JSONDecoder().decode(Site.self, from: Data(json.utf8))

        #expect(site.launchType == .url)
        #expect(site.appPath == nil)
    }

    @Test func decodesAppType() throws {
        let json =
            #"{"name":"Slack","url":"","width":800,"height":600,"x":0,"y":0,"launchType":"app","appPath":"/Applications/Slack.app"}"#
        let site = try JSONDecoder().decode(Site.self, from: Data(json.utf8))

        #expect(site.launchType == .app)
        #expect(site.appPath == "/Applications/Slack.app")
    }

    @Test func removedShellTypeIsNotALaunchType() {
        #expect(LaunchType(rawValue: LaunchType.removedShellRawValue) == nil)
        #expect(LaunchType.allCases == [.url, .app, .finder])
    }

    @Test func roundTripsAppType() throws {
        let original = Site(
            name: "App", url: "", width: 800, height: 600,
            launchType: .app, appPath: "/Applications/Safari.app")

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Site.self, from: data)

        #expect(decoded == original)
    }
}

@Suite("Window Size Presets")
struct WindowSizePresetTests {
    @Test func providesPresetLabelsInDisplayOrder() {
        #expect(
            WindowSizePresets.all.map(\.label) == [
                "Compact", "Standard", "Comfortable", "Wide", "Workspace", "Max",
                "Sidebar", "Tall", "Document", "Half",
            ])
        #expect(
            WindowSizePresets.presets(for: .landscape).map(\.id) == [
                "compact", "standard", "comfortable", "wide", "workspace", "max",
            ])
        #expect(
            WindowSizePresets.presets(for: .portrait).map(\.id) == [
                "sidebar", "tall", "document", "half",
            ])
    }

    @Test("each tab holds windows of that shape on a 16:10 or 16:9 screen")
    func orientationMatchesShape() {
        for screenAspect in [16.0 / 10, 16.0 / 9] {
            for preset in WindowSizePresets.all {
                let width =
                    preset.aspectRatio.map { _ in 1.6 } ?? preset.widthRatio * screenAspect
                let height = preset.aspectRatio.map { _ in 1.0 } ?? preset.heightRatio
                #expect(
                    (width > height) == (preset.orientation == .landscape),
                    "\(preset.id) on \(screenAspect)")
            }
        }
    }

    @Test("Focus left the list but saved items keep opening at the same size")
    func retiredFocusStillResolves() {
        #expect(!WindowSizePresets.all.contains { $0.id == "focus" })
        #expect(WindowSizePresets.preset(withID: "focus") == WindowSizePresets.focus)
        #expect(WindowSizePresets.focus.widthRatio == 0.55)
        #expect(WindowSizePresets.focus.heightRatio == 0.58)
    }

    @Test func initialRecommendationsMatchLaunchType() {
        #expect(
            InitialWindowSizeRecommendations.recommendation(for: .url)
                == InitialWindowSizeRecommendation(
                    widthRatio: 0.66, heightRatio: 0.66,
                    aspectRatio: Defaults.defaultWindowAspectRatio,
                    sizePresetID: WindowSizePresets.standard.id))
        #expect(
            InitialWindowSizeRecommendations.recommendation(for: .app)
                == InitialWindowSizeRecommendation(
                    widthRatio: 0.74, heightRatio: 0.76, aspectRatio: nil,
                    sizePresetID: WindowSizePresets.comfortable.id))
        #expect(
            InitialWindowSizeRecommendations.recommendation(for: .finder)
                == InitialWindowSizeRecommendation(
                    widthRatio: 0.42, heightRatio: 0.46, aspectRatio: nil,
                    sizePresetID: WindowSizePresets.compact.id))
    }
}

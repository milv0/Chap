import CoreGraphics
import Foundation
import Testing

@testable import Chap

@Suite("Center Window")
struct CenterWindowPolicyTests {
    private func site(_ name: String, key: String?) -> Site {
        Site(name: name, url: "https://\(name).example", width: 800, height: 600, shortcut: key)
    }

    @Test("the default key is ⌥/ and it is registered when nothing else uses it")
    func defaultKey() {
        #expect(Config(sites: []).centerWindowShortcut == "/")
        #expect(
            CenterWindowPolicy.registeredKey(
                "/", sites: [], quickNoteKey: "N", coverScreensKey: "L") == "/")
    }

    @Test("a launcher, Quick Note, or Cover Screens keeps its key first")
    func othersComeFirst() {
        let sites = [site("Docs", key: "/")]
        #expect(
            CenterWindowPolicy.registeredKey(
                "/", sites: sites, quickNoteKey: nil, coverScreensKey: nil) == nil)
        #expect(
            CenterWindowPolicy.conflict(
                for: "/", sites: sites, quickNoteKey: nil, coverScreensKey: nil)
                == .site(name: "Docs"))
        #expect(
            CenterWindowPolicy.conflict(
                for: "n", sites: [], quickNoteKey: "N", coverScreensKey: nil)
                == .feature(name: "Quick Note"))
        #expect(
            CenterWindowPolicy.conflict(
                for: "L", sites: [], quickNoteKey: nil, coverScreensKey: "L")
                == .feature(name: "Cover Screens"))
        #expect(
            CenterWindowPolicy.conflict(
                for: ".", sites: [], quickNoteKey: nil, coverScreensKey: nil) == .reserved)
    }

    @Test("an older launcher on ⌥/ stays valid, but the editor steers new keys away")
    func launcherEditorOnly() {
        let config = Config(sites: [site("Docs", key: "/")])
        #expect(validateConfig(config).isValid)
        #expect(
            QuickNoteShortcutPolicy.launcherConflict(
                for: "/", quickNoteKey: nil, coverScreensKey: nil, centerWindowKey: "/")
                == .feature(name: "Center Window"))
    }

    @Test("the key is saved, can be turned off, and older configs get ⌥/")
    func configRoundTrip() throws {
        let missing = try JSONDecoder().decode(Config.self, from: Data(#"{"sites":[]}"#.utf8))
        #expect(missing.centerWindowShortcut == "/")
        let off = try JSONDecoder().decode(
            Config.self, from: Data(#"{"centerWindowShortcut":"","sites":[]}"#.utf8))
        #expect(off.centerWindowShortcut == nil)
        let custom = Config(centerWindowShortcut: "k", sites: [])
        #expect(custom.centerWindowShortcut == "K")
        let decoded = try JSONDecoder().decode(
            Config.self, from: JSONEncoder().encode(custom))
        #expect(decoded.centerWindowShortcut == "K")
        let vm = SettingsViewModel(config: Config(sites: []))
        vm.centerWindowShortcut = nil
        #expect(vm.hasChanges)
        #expect(vm.config.centerWindowShortcut == nil)
    }

    @Test("the hot key list includes Center Window after the other Chap keys")
    func hotKeyRegistration() {
        let registrations = globalHotKeyRegistrations(
            for: [], optionShortcutsEnabled: true, quickNoteKey: "N", coverScreensKey: "L",
            centerWindowKey: "/")
        #expect(
            registrations.last == GlobalHotKeyRegistration(character: "/", action: .centerWindow))
        #expect(
            globalHotKeyRegistrations(
                for: [], optionShortcutsEnabled: false, centerWindowKey: "/"
            ).isEmpty)
    }

    @Test("the window keeps its size and lands in the middle of the visible frame")
    func centeredFrame() {
        // 1512×982 화면, 메뉴 막대 33pt, Dock 없음. AppKit 좌표(아래 원점) → AX 좌표(위 원점).
        let visible = CGRect(x: 0, y: 0, width: 1512, height: 949)
        let frame = CenterWindowPolicy.centeredFrame(
            windowSize: CGSize(width: 800, height: 600), visibleFrame: visible,
            primaryHeight: 982)
        #expect(frame.size == CGSize(width: 800, height: 600))
        #expect(frame.origin.x == 356)
        // 메뉴 막대 33pt 아래, 남는 349pt의 절반(정수 pt로 내림).
        #expect(frame.origin.y == 207)
    }

    @Test("a window bigger than the screen shrinks to fit")
    func shrinksToFit() {
        let visible = CGRect(x: 0, y: 0, width: 1512, height: 949)
        let frame = CenterWindowPolicy.centeredFrame(
            windowSize: CGSize(width: 2000, height: 1200), visibleFrame: visible,
            primaryHeight: 982)
        #expect(frame.size == CGSize(width: 1512, height: 949))
        #expect(frame.origin == CGPoint(x: 0, y: 33))
    }

    @Test("a fixed-size window keeps its size and lands in the middle")
    func fixedSizeWindowKeepsSize() {
        let visible = CGRect(x: 0, y: 0, width: 1512, height: 949)
        let frame = CenterWindowPolicy.centeredFrame(
            windowSize: CGSize(width: 230, height: 408), visibleFrame: visible,
            primaryHeight: 982, canResize: false)
        #expect(frame.size == CGSize(width: 230, height: 408))
        #expect(frame.origin == CGPoint(x: 641, y: 303))
    }

    @Test("a fixed-size window bigger than the screen pins to the top left of the visible frame")
    func fixedSizeWindowBiggerThanScreenPinsTopLeft() {
        let visible = CGRect(x: 0, y: 0, width: 1512, height: 949)
        let frame = CenterWindowPolicy.centeredFrame(
            windowSize: CGSize(width: 2000, height: 1200), visibleFrame: visible,
            primaryHeight: 982, canResize: false)
        #expect(frame.size == CGSize(width: 2000, height: 1200))
        #expect(frame.origin == CGPoint(x: 0, y: 33))
    }
}

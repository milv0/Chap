import AppKit
import Foundation
import Testing

@testable import Chap

@Suite("Quick Note shortcut")
struct QuickNoteShortcutTests {
    private func site(_ name: String, _ shortcut: String?) -> Site {
        Site(
            name: name, url: "https://example.com/\(name)", width: 800, height: 600,
            shortcut: shortcut)
    }

    @Test("input becomes one uppercase key, or off when empty")
    func normalizes() {
        #expect(QuickNoteShortcutPolicy.normalized("n") == "N")
        #expect(QuickNoteShortcutPolicy.normalized("  q ") == "Q")
        #expect(QuickNoteShortcutPolicy.normalized("") == nil)
        #expect(QuickNoteShortcutPolicy.normalized("   ") == nil)
        #expect(QuickNoteShortcutPolicy.normalized(nil) == nil)
    }

    @Test("a launcher can't take a key another launcher or a Tools feature already uses")
    func launcherConflicts() {
        let others = [site("Slack", "s"), site("Docs", "D")]
        #expect(
            QuickNoteShortcutPolicy.launcherConflict(
                for: "S", otherSites: others, quickNoteKey: "N", coverScreensKey: "L")
                == .site(name: "Slack"))
        #expect(
            QuickNoteShortcutPolicy.launcherConflict(
                for: "n", otherSites: others, quickNoteKey: "N", coverScreensKey: "L")
                == .feature(name: "Quick Note"))
        #expect(
            QuickNoteShortcutPolicy.launcherConflict(
                for: "K", otherSites: others, quickNoteKey: "N", coverScreensKey: "L")
                == nil)
    }

    @Test("site shortcuts and reserved keys win over Quick Note")
    func conflicts() {
        let sites = [site("Notes", "n"), site("Docs", "D")]
        #expect(QuickNoteShortcutPolicy.conflict(for: "N", sites: sites) == .site(name: "Notes"))
        #expect(QuickNoteShortcutPolicy.conflict(for: ".", sites: sites) == .reserved)
        #expect(QuickNoteShortcutPolicy.conflict(for: "Q", sites: sites) == nil)
        #expect(QuickNoteShortcutPolicy.conflict(for: nil, sites: sites) == nil)
    }

    @Test("the key is registered whenever it is set and free; the notch does not matter")
    func registeredKey() {
        func key(_ shortcut: String?, sites: [Site] = []) -> String? {
            QuickNoteShortcutPolicy.registeredKey(shortcut: shortcut, sites: sites)
        }
        #expect(key("N") == "N")
        #expect(key(nil) == nil)
        #expect(key("") == nil)
        #expect(key(".") == nil)
        #expect(key("N", sites: [site("Notes", "N")]) == nil)
    }

    @Test("older configs get ⌥N; an empty value stays off; the key round-trips")
    func configDecoding() throws {
        let missing = try JSONDecoder().decode(Config.self, from: Data(#"{"sites": []}"#.utf8))
        #expect(missing.notchQuickNoteShortcut == "N")

        let off = try JSONDecoder().decode(
            Config.self, from: Data(#"{"notchQuickNoteShortcut": "", "sites": []}"#.utf8))
        #expect(off.notchQuickNoteShortcut == nil)

        for value in ["Q", nil] as [String?] {
            let config = Config(notchQuickNoteShortcut: value, sites: [])
            let decoded = try JSONDecoder().decode(
                Config.self, from: JSONEncoder().encode(config))
            #expect(decoded.notchQuickNoteShortcut == value)
        }
    }

    @Test("⌥key registers after the site shortcuts")
    func hotKeyRegistration() {
        let registrations = globalHotKeyRegistrations(
            for: [site("Docs", "D")], optionShortcutsEnabled: true, quickNoteKey: "N")
        #expect(
            registrations.suffix(2) == [
                GlobalHotKeyRegistration(character: "D", action: .launchSite(index: 0)),
                GlobalHotKeyRegistration(character: "N", action: .openQuickNote),
            ])
        #expect(
            globalHotKeyRegistrations(for: [], optionShortcutsEnabled: false, quickNoteKey: "N")
                .isEmpty)
    }
}

@Suite("Quick Note window", .serialized)
@MainActor
struct QuickNoteWindowTests {
    /// 고정 preview 내용과 비활성 autosave를 주입해 사용자의 Quick Note 파일·창 크기 설정을 읽거나 쓰지 않는다.
    @Test("Escape closes the note window")
    func escapeCloses() throws {
        QuickNoteWindow.show(previewText: "", frameAutosaveName: nil)
        let window = try #require(NSApp.windows.first { $0 is QuickNoteNSWindow })
        defer { if QuickNoteWindow.isOpen { window.close() } }
        #expect(QuickNoteWindow.isOpen)

        let escape = try #require(
            NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0,
                windowNumber: window.windowNumber, context: nil, characters: "\u{1B}",
                charactersIgnoringModifiers: "\u{1B}", isARepeat: false, keyCode: 53))
        // 닫기 직전 남은 입력을 파일에 쓰라는 요청이 나가야 한다(Esc로 닫아도 저장된다).
        var didRequestFlush = false
        let observer = NotificationCenter.default.addObserver(
            forName: NotchQuickNoteView.flushRequest, object: nil, queue: nil
        ) { _ in didRequestFlush = true }
        defer { NotificationCenter.default.removeObserver(observer) }

        // 실제 앱에서는 local key monitor가 이 함수를 부른다. Esc는 삼켜서 TextEditor로 내려가지 않는다.
        #expect(QuickNoteWindow.handleKeyDown(escape) == nil)
        #expect(!QuickNoteWindow.isOpen)
        #expect(didRequestFlush)
    }

    @Test("the borderless note window can take keys, so typing and Esc reach it")
    func borderlessWindowTakesKeys() throws {
        QuickNoteWindow.show(previewText: "", frameAutosaveName: nil)
        let window = try #require(NSApp.windows.first { $0 is QuickNoteNSWindow })
        defer { if QuickNoteWindow.isOpen { window.close() } }
        #expect(window.styleMask.contains(.borderless))
        #expect(window.styleMask.contains(.resizable))
        #expect(window.canBecomeKey)
    }

    @Test("other keys and other windows pass through")
    func otherKeysPassThrough() throws {
        QuickNoteWindow.show(previewText: "", frameAutosaveName: nil)
        let window = try #require(NSApp.windows.first { $0 is QuickNoteNSWindow })
        defer { if QuickNoteWindow.isOpen { window.close() } }

        func key(_ code: UInt16, windowNumber: Int) throws -> NSEvent {
            try #require(
                NSEvent.keyEvent(
                    with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0,
                    windowNumber: windowNumber, context: nil, characters: "a",
                    charactersIgnoringModifiers: "a", isARepeat: false, keyCode: code))
        }
        // 다른 키는 그대로 편집기로 간다.
        let letter = try key(0, windowNumber: window.windowNumber)
        #expect(QuickNoteWindow.handleKeyDown(letter) === letter)
        // 다른 창의 Esc는 그 창이 처리한다.
        let elsewhere = try key(53, windowNumber: 0)
        #expect(QuickNoteWindow.handleKeyDown(elsewhere) === elsewhere)
        #expect(QuickNoteWindow.isOpen)
    }

    @Test("opening the note again brings a moved window back to where it first opened")
    func reopenRecenters() throws {
        QuickNoteWindow.show(previewText: "", frameAutosaveName: nil)
        let window = try #require(
            NSApp.windows.first { $0 is QuickNoteNSWindow && $0.isVisible })
        defer { if QuickNoteWindow.isOpen { window.close() } }
        let home = window.frame.origin
        window.setFrameOrigin(NSPoint(x: home.x - 300, y: home.y - 200))

        QuickNoteWindow.show(previewText: "", frameAutosaveName: nil)
        // 0.2초 애니메이션이 끝날 때까지 기다린다.
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))

        #expect(window.frame.origin == home, "moved to \(window.frame.origin), home \(home)")
        #expect(NSApp.windows.filter { $0 is QuickNoteNSWindow && $0.isVisible }.count == 1)
    }

    @Test("⌘1–⌘7 switch pages; other numbers and modifiers pass through")
    func pageShortcuts() throws {
        QuickNoteWindow.show(previewText: "", frameAutosaveName: nil)
        // 앞선 테스트가 닫은 창도 NSApp.windows에 남아 있으니 지금 떠 있는 창을 고른다.
        let window = try #require(
            NSApp.windows.first { $0 is QuickNoteNSWindow && $0.isVisible })
        defer { if QuickNoteWindow.isOpen { window.close() } }

        func key(_ character: String, _ modifiers: NSEvent.ModifierFlags) throws -> NSEvent {
            try #require(
                NSEvent.keyEvent(
                    with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0,
                    windowNumber: window.windowNumber, context: nil, characters: character,
                    charactersIgnoringModifiers: character, isARepeat: false, keyCode: 19))
        }
        var requested: [Int] = []
        let observer = NotificationCenter.default.addObserver(
            forName: NotchQuickNoteView.selectPageRequest, object: nil, queue: nil
        ) { note in if let page = note.object as? Int { requested.append(page) } }
        defer { NotificationCenter.default.removeObserver(observer) }

        #expect(QuickNoteWindow.handleKeyDown(try key("2", .command)) == nil)
        #expect(QuickNoteWindow.handleKeyDown(try key("7", .command)) == nil)
        #expect(requested == [2, 7])
        // 8쪽은 없고, ⌘⇧2와 그냥 2는 편집기로 간다.
        let eight = try key("8", .command)
        #expect(QuickNoteWindow.handleKeyDown(eight) === eight)
        let shifted = try key("2", [.command, .shift])
        #expect(QuickNoteWindow.handleKeyDown(shifted) === shifted)
        let plain = try key("2", [])
        #expect(QuickNoteWindow.handleKeyDown(plain) === plain)
        #expect(requested == [2, 7])
    }
}

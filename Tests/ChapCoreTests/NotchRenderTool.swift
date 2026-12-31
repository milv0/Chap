import AppKit
import SwiftUI
import Testing

@testable import Chap

/// 개발용 노치 오프스크린 렌더 도구. 평소 테스트 실행에서는 건너뛴다.
///
///     TEST_RUNNER_CHAP_NOTCH_RENDER_DIR=/path/to/dir xcodebuild ... test
///
/// 현재 `~/.chap.json`, 스크린샷 폴더, Chap Drop 파일로 실제와 같은 도커를 그려
/// `notch-glass-light.png`, `notch-glass-dark.png`, `notch-custom.png`를 저장한다.
/// Liquid Glass 재질과 NSView 기반 뷰(메모 입력칸, 카메라 미리보기)는 오프스크린에서
/// 그려지지 않으므로 Glass는 비슷한 밝기의 배경 위 투명 도커로 근사한다.
@Suite("Notch render tool", .serialized)
@MainActor
struct NotchRenderTool {
    /// `.enabled(if:)` 조건은 비동기 컨텍스트에서 읽으므로 main actor에 묶지 않는다.
    nonisolated static let outputDirectory = ProcessInfo.processInfo.environment[
        "CHAP_NOTCH_RENDER_DIR"]

    @Test(
        "render the notch dock to PNG",
        .enabled(if: NotchRenderTool.outputDirectory != nil))
    func render() async throws {
        let directory = URL(fileURLWithPath: try #require(Self.outputDirectory), isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let config = (try? ConfigStore().load(connectedDisplays: []).config) ?? .default

        let shots = await withCheckedContinuation { continuation in
            ScreenshotShelf.recentScreenshotsAsync { continuation.resume(returning: $0) }
        }
        ScreenshotShelf.previewOverride = shots
        let downloads = await withCheckedContinuation { continuation in
            DownloadsShelf.recentFilesAsync { continuation.resume(returning: $0) }
        }
        DownloadsShelf.previewOverride = downloads
        // 렌더에는 다운로드 칸을 빈 칸 자리에 넣어 본다 (설정 파일은 바꾸지 않는다).
        var previewWidgets = config.notchWidgets
        if !previewWidgets.contains(.downloads), let gap = previewWidgets.firstIndex(of: .none) {
            previewWidgets[gap] = .downloads
        }
        if !previewWidgets.contains(.awake), let gap = previewWidgets.firstIndex(of: .none) {
            previewWidgets[gap] = .awake
        }
        let previewSlots = NotchSlotContent.slots(widgets: previewWidgets, sites: config.sites)
        // 할 일 칸 미리보기: 마지막 위젯 칸을 To-do로 바꾼다 (설정 파일은 바꾸지 않는다).
        var todoWidgets = previewWidgets
        if !todoWidgets.contains(.todo) { todoWidgets[NotchWidget.slotCount - 1] = .todo }
        let todoSlots = NotchSlotContent.slots(widgets: todoWidgets, sites: config.sites)
        // Launchers(Sites·Finder 목록) 옆에 Apps(아이콘) 칸을 둔다.
        let launcherSlots = NotchSlotContent.slots(
            widgets: [.screenshots, .downloads, .launchers, .apps, .awake, .todo],
            sites: config.sites)
        let now = Date()
        let previewTodos = [
            TodoItem(title: "Send the Q4 deck to Jun", created: now),
            TodoItem(title: "Book dentist", created: now.addingTimeInterval(1)),
            TodoItem(
                title: "Review Chap 2.8 notes", isDone: true, created: now.addingTimeInterval(2),
                completed: now),
        ]
        NotchTodoView.previewItems = previewTodos
        let drops = await withCheckedContinuation { continuation in
            ChapDrop.recentFilesAsync(limit: DropPolicy.maxDockItems) {
                continuation.resume(returning: $0)
            }
        }
        ChapDrop.previewOverride = drops
        defer {
            ScreenshotShelf.previewOverride = nil
            NotchTodoView.previewItems = nil
            DownloadsShelf.previewOverride = nil
            DownloadsShelf.previewHoveredURL = nil
            ChapDrop.previewOverride = nil
            NotchFocusView.previewMode = nil
            NotchLaunchersTabPreview.tab = nil
            NotchSystemBar.previewSample = nil
            NotchSystemBar.previewStorage = nil
            NotchTextToolsView.previewInput = nil
            NotchLaunchersTabPreview.titleHovered = false
            DS.accentChoice = .default
        }

        let variants: [(String, NotchPanelStyle, ColorScheme, Color)] = [
            ("notch-glass-light", .glass, .light, Color(white: 0.92)),
            ("notch-glass-light-empty-drop", .glass, .light, Color(white: 0.92)),
            ("notch-glass-light-drop-target", .glass, .light, Color(white: 0.92)),
            ("notch-glass-dark-drop-target", .glass, .dark, Color(white: 0.16)),
            ("notch-glass-light-focus-on", .glass, .light, Color(white: 0.92)),
            ("notch-glass-light-collapsed", .glass, .light, Color(white: 0.92)),
            ("notch-custom-collapsed", .custom, .dark, Color(white: 0.55)),
            ("notch-guides-collapsed", .glass, .light, Color(white: 0.92)),
            ("notch-glass-light-download-hover", .glass, .light, Color(white: 0.92)),
            ("notch-glass-light-empty-shelves", .glass, .light, Color(white: 0.92)),
            ("notch-glass-light-todo", .glass, .light, Color(white: 0.92)),
            ("notch-glass-dark-todo", .glass, .dark, Color(white: 0.16)),
            ("notch-glass-light-todo-empty", .glass, .light, Color(white: 0.92)),
            ("notch-glass-dark-todo-empty", .glass, .dark, Color(white: 0.16)),
            ("notch-glass-light-timer", .glass, .light, Color(white: 0.92)),
            ("notch-glass-dark-timer-running", .glass, .dark, Color(white: 0.16)),
            ("notch-glass-light-timer-focus-on", .glass, .light, Color(white: 0.92)),
            ("notch-glass-light-launchers", .glass, .light, Color(white: 0.92)),
            ("notch-glass-dark-launchers", .glass, .dark, Color(white: 0.16)),
            ("notch-glass-dark", .glass, .dark, Color(white: 0.16)),
            ("notch-custom", .custom, .dark, Color(white: 0.55)),
            // 대표 색을 바꾼 모습 (Settings → General → Accent Color).
            ("notch-glass-dark-accent-orange", .glass, .dark, Color(white: 0.16)),
            ("notch-glass-light-accent-green", .glass, .light, Color(white: 0.92)),
            // System을 칸 대신 도커 아래 한 줄로 (Settings → Notch → Slots → Bottom Line).
            ("notch-glass-light-bottomline", .glass, .light, Color(white: 0.92)),
            ("notch-glass-dark-bottomline-high", .glass, .dark, Color(white: 0.16)),
            ("notch-custom-bottomline", .custom, .dark, Color(white: 0.55)),
            // 칸을 두 개만 쓰거나 하나도 안 쓰면 도커가 검정 띠 폭까지 좁아진다.
            ("notch-glass-light-two-slots", .glass, .light, Color(white: 0.92)),
            ("notch-glass-dark-no-slots", .glass, .dark, Color(white: 0.16)),
            ("notch-glass-light-text-tools", .glass, .light, Color(white: 0.92)),
            ("notch-glass-dark-text-tools", .glass, .dark, Color(white: 0.16)),
        ]
        for (name, style, scheme, backdrop) in variants {
            DS.accentChoice =
                name.hasSuffix("-accent-orange")
                ? .orange : name.hasSuffix("-accent-green") ? .green : .default
            // 빈 Drop 상태(상자만, 숫자 없음)도 한 장 그린다.
            ChapDrop.previewOverride = name.hasSuffix("empty-drop") ? [] : drops
            // 빈 선반: 두 선반을 비운 채 그린다 (안내 한 줄 + 좁아진 칸).
            let emptyShelves = name.hasSuffix("empty-shelves")
            ScreenshotShelf.previewOverride = emptyShelves ? [] : shots
            DownloadsShelf.previewOverride = emptyShelves ? [] : downloads
            // 마우스를 올린 것처럼 두 번째 다운로드의 전체 파일명 말풍선을 띄운다.
            DownloadsShelf.previewHoveredURL =
                name.hasSuffix("download-hover") && downloads.count > 1 ? downloads[1] : nil
            // 비동기로 채우는 이미지를 그리기 직전에 캐시에 넣는다 (NSCache는 언제든 비울 수 있다).
            for site in config.sites where site.launchType == .app {
                if let path = site.appPath { _ = await AppIconLoader.icon(forAppPath: path) }
            }
            for url in shots {
                if ScreenshotShelfPolicy.isMovie(fileName: url.lastPathComponent) {
                    _ = await ThumbnailLoader.movieImage(for: url, maxPixelSize: 96)
                } else {
                    _ = await ThumbnailLoader.image(for: url, maxPixelSize: 96)
                }
            }
            // 캐시가 비워질 수 있으니 그리기 직전에 한 번 더 채운다.
            for site in config.sites where site.launchType == .app {
                if let path = site.appPath { _ = await AppIconLoader.icon(forAppPath: path) }
            }
            let reveal = NotchRevealModel()
            reveal.revealed = true
            // 파일을 끌어온 상태: Drop here 레이어와 테두리 빛 줄기.
            reveal.isDropTargetActive = name.hasSuffix("-drop-target")
            reveal.glowPalette = name.hasPrefix("notch-glass-dark") ? .chap : .colorful
            reveal.collapsedWidgets =
                name.hasSuffix("-collapsed") ? [.screenshots, .downloads] : []
            NotchTodoView.previewHoveredIndex = name == "notch-glass-light-todo" ? 1 : nil
            // 빈 To-do: 항목 없이 추가 줄만 있는 모습.
            NotchTodoView.previewItems = name.hasSuffix("todo-empty") ? [] : previewTodos
            // Focus 칸은 이름에 "-timer"가 있으면 Timer 모드로 그린다.
            NotchFocusView.previewMode = name.contains("-timer") ? .timer : .keepAwake
            // Launchers 칸: 라이트는 Sites 탭, 다크는 Finder 탭을 그린다.
            NotchLaunchersTabPreview.tab = name.hasSuffix("dark-launchers") ? .finder : .url
            // 다크 렌더는 고른 탭 제목에 마우스를 올린 상태(›)로 그린다.
            NotchLaunchersTabPreview.titleHovered = name.hasSuffix("dark-launchers")
            let gigabyte: UInt64 = 1_073_741_824
            NotchSystemBar.previewSample =
                name.hasSuffix("-bottomline-high")
                ? (cpu: 0.92, used: gigabyte * 145 / 10, total: 16 * gigabyte)
                : (cpu: 0.23, used: gigabyte * 98 / 10, total: 16 * gigabyte)
            // Text Tools: 다크 렌더는 UTC 시각을 붙여 넣은 모습.
            NotchTextToolsView.previewInput =
                name == "notch-glass-dark-text-tools" ? "2026-12-26T05:00:00Z" : nil
            // 494 GB 디스크. 높은 렌더는 거의 찬 모습(주황).
            NotchSystemBar.previewStorage =
                name.hasSuffix("-bottomline-high")
                ? (available: 31_000_000_000, total: 494_000_000_000)
                : (available: 312_000_000_000, total: 494_000_000_000)
            reveal.bottomOpacity = config.notchPanelOpacity
            reveal.colorHex = config.notchPanelColorHex
            let panel = NotchLauncherPanelView(
                minWidth: NotchLauncherPolicy.dockMinWidth(notchWidth: 185), topInset: 32,
                stripPlateauHalfWidth: 92.5 + 110,
                awakeSessionEnd: name.hasSuffix("focus-on")
                    ? Date().addingTimeInterval(3 * 3600 + 25 * 60) : nil, style: style,
                slots: name.hasSuffix("-todo") || name.hasSuffix("-todo-empty")
                    ? todoSlots
                    : name.hasSuffix("-launchers")
                        ? launcherSlots
                        : name.hasSuffix("-text-tools")
                            ? Array(previewSlots.prefix(3)) + [.textTools]
                            : name.hasSuffix("-two-slots")
                                ? Array(previewSlots.suffix(2))
                                : name.hasSuffix("-no-slots") ? [] : previewSlots,
                showsMirror: config.notchMirrorEnabled,
                showsNote: config.notchQuickNoteEnabled,
                showsCoverScreens: config.notchCoverScreensEnabled,
                showsSystemBar: name.contains("-bottomline") || name.hasSuffix("-slots"),
                onLaunch: { _ in },
                timerEndProvider: {
                    name.hasSuffix("timer-running") ? Date().addingTimeInterval(18 * 60 + 42) : nil
                },
                showsShoulderGuides: name.hasPrefix("notch-guides"),
                reveal: reveal)
            let view =
                panel
                .fixedSize()
                .padding(24)
                .background(backdrop)
                .environment(\.colorScheme, scheme)
            // ImageRenderer는 AppKit 기반 뷰가 섞이면 전체를 대체 이미지로 그린다.
            // 화면 밖 창에 NSHostingView를 올려 레이어를 직접 비트맵으로 그린다.
            let png = try Self.renderPNG(view)
            try png.write(to: directory.appendingPathComponent("\(name).png"))
        }
    }

    /// 접힌 노치 왼쪽 타이머 배지를 하드웨어 노치(검정) 옆에 그린다.
    @Test("render the collapsed timer badge", .enabled(if: NotchRenderTool.outputDirectory != nil))
    func renderTimerBadge() throws {
        let directory = URL(fileURLWithPath: try #require(Self.outputDirectory), isDirectory: true)
        let notch = CGRect(x: 0, y: 0, width: 185, height: 32)
        let frame = NotchLauncherPolicy.timerBadgeFrame(notchRect: notch)
        for (name, remaining) in [
            ("notch-timer-badge", 18.0 * 60 + 42), ("notch-timer-badge-last", 42.0),
        ] {
            let view = ZStack(alignment: .topLeading) {
                Color(white: 0.85)
                // 하드웨어 노치 자리
                // 하드웨어 노치 근사: 아래 모서리 13pt 연속 곡률(배지와 같은 값).
                UnevenRoundedRectangle(
                    bottomLeadingRadius: NotchGeometry.badgeCornerRadius,
                    bottomTrailingRadius: NotchGeometry.badgeCornerRadius, style: .continuous
                )
                .fill(Color.black)
                .frame(width: notch.width, height: notch.height)
                .offset(x: frame.width - NotchLauncherPolicy.dropBadgeNotchOverlap)
                NotchTimerBadgeView(endDate: Date().addingTimeInterval(remaining))
                    .frame(width: frame.width, height: frame.height)
            }
            .frame(width: frame.width + notch.width, height: 48)
            try Self.renderPNG(view).write(to: directory.appendingPathComponent("\(name).png"))
        }
    }

    @Test("render notch activities", .enabled(if: NotchRenderTool.outputDirectory != nil))
    func renderNotchActivities() async throws {
        let directory = URL(fileURLWithPath: try #require(Self.outputDirectory), isDirectory: true)
        let notch = CGSize(width: 185, height: 32)
        let screenshot =
            (try? FileManager.default.contentsOfDirectory(
                at: ScreenshotShelf.directory(), includingPropertiesForKeys: nil))?
            .first { $0.pathExtension.lowercased() == "png" }
            ?? URL(fileURLWithPath: "/tmp/missing.png")
        let cases: [(String, NotchActivity)] = [
            ("notch-activity-volume", .level(.volume, value: 0.62)),
            ("notch-activity-brightness", .level(.brightness, value: 0.28)),
            (
                "notch-activity-charging",
                .power(PowerState(isPluggedIn: true, isCharging: true, percent: 82))
            ),
            (
                "notch-activity-plugged-full",
                .power(PowerState(isPluggedIn: true, isCharging: false, percent: 100))
            ),
            (
                "notch-activity-battery",
                .power(PowerState(isPluggedIn: false, isCharging: false, percent: 64))
            ),
            ("notch-activity-screenshot", .screenshot(screenshot)),
            (
                "notch-activity-download",
                .download(URL(fileURLWithPath: "/tmp/Quarterly Report Final v3.pdf"))
            ),
            (
                "notch-activity-download-hover",
                .download(URL(fileURLWithPath: "/tmp/Quarterly Report Final v3.pdf"))
            ),
        ]
        if screenshot.path != "/tmp/missing.png" {
            _ = await ThumbnailLoader.image(for: screenshot, maxPixelSize: 240)
        }
        for (name, activity) in cases {
            let model = NotchActivityModel()
            model.activity = activity
            model.isExpanded = true
            model.isHovered = name.hasSuffix("-hover")
            let size = NotchActivityView.size(
                notchWidth: notch.width, notchHeight: notch.height, hasActions: true)
            let view = ZStack(alignment: .top) {
                Color(white: 0.85)
                UnevenRoundedRectangle(
                    bottomLeadingRadius: NotchGeometry.badgeCornerRadius,
                    bottomTrailingRadius: NotchGeometry.badgeCornerRadius, style: .continuous
                )
                .fill(Color.black)
                .frame(width: notch.width, height: notch.height)
                NotchActivityView(model: model, notchWidth: notch.width, notchHeight: notch.height)
                    .frame(width: size.width, height: size.height)
            }
            .frame(width: size.width + 40, height: size.height + 16)
            try Self.renderPNG(view).write(to: directory.appendingPathComponent("\(name).png"))
        }
    }

    /// 닫히는 검정 띠 위로 타이머 배지를 먼저 올린 중간 프레임. 배지가
    /// 띠에서 끊겨 튀어나오지 않고 노치 왼쪽으로 자연스럽게 이어지는지 본다.
    @Test(
        "render the timer badge joined to the closing strip",
        .enabled(if: NotchRenderTool.outputDirectory != nil))
    func renderTimerBadgeClosingTransition() throws {
        let directory = URL(fileURLWithPath: try #require(Self.outputDirectory), isDirectory: true)
        let dockWidth: CGFloat = 640
        let notch = CGRect(x: (dockWidth - 185) / 2, y: 0, width: 185, height: 32)
        let badge = NotchLauncherPolicy.timerBadgeFrame(notchRect: notch)
        let view = ZStack(alignment: .topLeading) {
            Color(white: 0.85)
            PressedStripShape(
                plateauHalfWidth: notch.width / 2 + NotchGeometry.stripPlateauSideWidth,
                centerDepth: notch.height,
                edgeDepth: 0
            )
            .fill(Color.black)
            .frame(width: dockWidth, height: 48)
            NotchTimerBadgeView(endDate: Date().addingTimeInterval(18 * 60 + 42))
                .frame(width: badge.width, height: badge.height)
                .offset(x: badge.minX, y: badge.minY)
        }
        .frame(width: dockWidth, height: 64)
        try Self.renderPNG(view).write(
            to: directory.appendingPathComponent("notch-timer-badge-closing.png"))
    }

    /// 실제 메모 파일을 읽지 않는 고정 문구로 Quick Note의 불투명 custom card를 확인한다.
    @Test(
        "render the custom Quick Note window chrome",
        .enabled(if: NotchRenderTool.outputDirectory != nil))
    func renderQuickNoteWindowChrome() throws {
        let directory = URL(fileURLWithPath: try #require(Self.outputDirectory), isDirectory: true)
        // 빨강 페이지에 글이 있고 주황·초록에도 글이 있다. "-empty"는 비어 있는 노랑 페이지를 고른 모습이다.
        NotchQuickNoteView.previewFilledPages = [1, 2, 4]
        defer {
            NotchQuickNoteView.previewPage = nil
            NotchQuickNoteView.previewFilledPages = nil
        }
        for (name, scheme, backdrop, page, text) in [
            (
                "quick-note-window-light", ColorScheme.light, Color(white: 0.92), 1,
                "Draft the launch notes before the stand-up."
            ),
            (
                "quick-note-window-dark", .dark, Color(white: 0.16), 1,
                "Draft the launch notes before the stand-up."
            ),
            ("quick-note-window-light-empty", .light, Color(white: 0.92), 3, ""),
        ] {
            NotchQuickNoteView.previewPage = page
            let view = QuickNoteWindowContent(previewText: text, onClose: {})
                .frame(width: 420, height: 320)
                .background(backdrop)
                .environment(\.colorScheme, scheme)
            try Self.renderPNG(view).write(
                to: directory.appendingPathComponent("\(name).png"))
        }
    }

    /// Tools가 보유한 ⌥N을 런처에 넣으려 할 때, 입력이 거부되고 빨간 안내가 보이는지 그린다.
    @Test(
        "render the launcher shortcut conflict",
        .enabled(if: NotchRenderTool.outputDirectory != nil))
    func renderLauncherShortcutConflict() throws {
        let directory = URL(fileURLWithPath: try #require(Self.outputDirectory), isDirectory: true)
        for (name, scheme) in [
            ("settings-launcher-shortcut-conflict-light", ColorScheme.light),
            ("settings-launcher-shortcut-conflict-dark", ColorScheme.dark),
        ] {
            let view = LauncherShortcutConflictPreview()
                .frame(width: 560, height: 440)
                .background(DS.surfaceBg)
                .environment(\.colorScheme, scheme)
            try Self.renderPNG(view).write(
                to: directory.appendingPathComponent("\(name).png"))
        }
    }

    private struct LauncherShortcutConflictPreview: View {
        @State private var site = Site(
            name: "Docs", url: "https://docs.example.com", width: 900, height: 700,
            shortcut: "N")

        var body: some View {
            SiteConfigView(
                site: $site,
                quickNoteShortcut: "N",
                coverScreensShortcut: "L"
            )
        }
    }

    /// Settings → Notch 화면을 그린다 (라이트·다크).
    @Test("render the Notch settings", .enabled(if: NotchRenderTool.outputDirectory != nil))
    func renderNotchSettings() throws {
        let directory = URL(fileURLWithPath: try #require(Self.outputDirectory), isDirectory: true)
        let config = (try? ConfigStore().load(connectedDisplays: []).config) ?? .default
        let cases = [
            ("settings-notch-light", ColorScheme.light),
            ("settings-notch-dark", ColorScheme.dark),
        ]
        for (name, scheme) in cases {
            let vm = SettingsViewModel(config: config)
            let view = NotchSettingsView(vm: vm, onSave: {})
                .frame(width: 600, height: 720)
                .environment(\.colorScheme, scheme)
            let png = try Self.renderPNG(view)
            try png.write(to: directory.appendingPathComponent("\(name).png"))
        }
        // 최소 Settings 창 전체를 탭별로 그리고 Launchers는 Dark도 확인한다.
        TrackpadSettingsView.previewForcesAvailability = true
        SettingsView.previewSelectedIndex = config.sites.isEmpty ? nil : 0
        defer {
            TrackpadSettingsView.previewForcesAvailability = false
            SettingsView.previewSelectedIndex = nil
            SettingsView.previewTab = nil
        }
        let fullCases: [(String, String, ColorScheme)] = [
            ("settings-full-launchers-light", "launchables", .light),
            ("settings-full-launchers-dark", "launchables", .dark),
            ("settings-full-general", "general", .light),
            ("settings-full-appearance", "appearance", .light),
            ("settings-full-notch", "notch", .light),
            ("settings-full-trackpad", "trackpad", .light),
            ("settings-full-tools", "tools", .light),
        ]
        for (name, tab, scheme) in fullCases {
            SettingsView.previewTab = tab
            let full = SettingsView(
                vm: SettingsViewModel(config: config), updateController: UpdateController()
            )
            .frame(width: SettingsView.minimumSize.width, height: SettingsView.minimumSize.height)
            .environment(\.colorScheme, scheme)
            try Self.renderPNG(full).write(
                to: directory.appendingPathComponent("\(name).png"))
        }
        // 대표 색을 보라로 바꾼 Appearance.
        DS.accentChoice = .purple
        defer { DS.accentChoice = .default }
        SettingsView.previewTab = "appearance"
        var purple = config
        purple.accentColor = .purple
        let accented = SettingsView(
            vm: SettingsViewModel(config: purple), updateController: UpdateController()
        )
        .frame(width: SettingsView.minimumSize.width, height: SettingsView.minimumSize.height)
        .environment(\.colorScheme, .light)
        try Self.renderPNG(accented).write(
            to: directory.appendingPathComponent("settings-full-appearance-purple.png"))
    }

    /// 실제 Settings 창(제목 막대 안의 표준 설정 툴바 포함)을 그린다. 툴바는 창 테두리가 그리므로
    /// 본문만 그리는 렌더로는 보이지 않는다.
    @Test(
        "render the Settings window with its toolbar",
        .enabled(if: NotchRenderTool.outputDirectory != nil))
    @MainActor
    func renderSettingsWindow() throws {
        let directory = URL(fileURLWithPath: try #require(Self.outputDirectory), isDirectory: true)
        let config = (try? ConfigStore().load(connectedDisplays: []).config) ?? .default
        for (name, tab, appearance) in [
            ("settings-window-launchers", SettingsTab.launchables, NSAppearance.Name.aqua),
            ("settings-window-general-dark", .general, .darkAqua),
        ] {
            let navigation = SettingsNavigation(tab: tab)
            let view = SettingsView(
                vm: SettingsViewModel(config: config), updateController: UpdateController(),
                navigation: navigation)
            let window = NSWindow(
                contentRect: NSRect(origin: .zero, size: SettingsView.initialSize),
                styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
            window.appearance = NSAppearance(named: appearance)
            window.isReleasedWhenClosed = false
            window.contentViewController = SettingsHostingController(rootView: view)
            let toolbar = SettingsToolbarController(navigation: navigation)
            toolbar.install(in: window)
            window.setFrameOrigin(NSPoint(x: -10_000, y: -10_000))
            window.orderFront(nil)
            RunLoop.main.run(until: Date().addingTimeInterval(0.5))
            let frameView = try #require(window.contentView?.superview)
            let rep = try #require(frameView.bitmapImageRepForCachingDisplay(in: frameView.bounds))
            frameView.cacheDisplay(in: frameView.bounds, to: rep)
            let png = try #require(rep.representation(using: .png, properties: [:]))
            try png.write(to: directory.appendingPathComponent("\(name).png"))
            window.orderOut(nil)
        }
    }

    /// Keep Awake·Timer가 도는 동안 하드웨어 노치 둘레를 두르는 빛(Notch Glow), 색 두 가지. 검정 노치는 하드웨어 대신
    /// 그린다. 화면에서는 Core Animation이 그리므로 `snapshot`으로 한 장을 뽑는다.
    @Test("render the notch glow", .enabled(if: NotchRenderTool.outputDirectory != nil))
    @MainActor
    func renderNotchGlow() throws {
        let directory = URL(fileURLWithPath: try #require(Self.outputDirectory), isDirectory: true)
        let notch = CGSize(width: 185, height: 32)
        for (name, palette, backdrop) in [
            (
                "notch-glow-colorful-light", NotchGlowPalette.colorful,
                NSColor(white: 0.92, alpha: 1)
            ),
            ("notch-glow-chap-dark", .chap, NSColor(white: 0.16, alpha: 1)),
            // Accent 빛은 고른 대표 색을 따른다.
            ("notch-glow-accent-orange-dark", .chap, NSColor(white: 0.16, alpha: 1)),
            ("notch-glow-accent-green-light", .chap, NSColor(white: 0.92, alpha: 1)),
        ] {
            DS.accentChoice =
                name.contains("-orange-") ? .orange : name.contains("-green-") ? .green : .default
            defer { DS.accentChoice = .default }
            let glow = NotchBeamFlash.makeGlowView(outlineSize: notch, palette: palette)
            let image = try #require(glow.snapshot())
            let size = glow.frame.size
            let scale: CGFloat = 2
            let rep = try #require(
                NSBitmapImageRep(
                    bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale),
                    pixelsHigh: Int(size.height * scale), bitsPerSample: 8, samplesPerPixel: 4,
                    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0,
                    bitsPerPixel: 0))
            let context = try #require(NSGraphicsContext(bitmapImageRep: rep))
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = context
            context.cgContext.scaleBy(x: scale, y: scale)
            backdrop.setFill()
            NSRect(origin: .zero, size: size).fill()
            NSColor.black.setFill()
            // 노치: 창 위쪽 가운데, 아래 모서리만 둥글게.
            let notchRect = NSRect(
                x: (size.width - notch.width) / 2, y: size.height - notch.height,
                width: notch.width, height: notch.height)
            let notchPath = NSBezierPath()
            notchPath.move(to: NSPoint(x: notchRect.minX, y: notchRect.maxY))
            notchPath.line(to: NSPoint(x: notchRect.minX, y: notchRect.minY + 13))
            notchPath.appendArc(
                withCenter: NSPoint(x: notchRect.minX + 13, y: notchRect.minY + 13), radius: 13,
                startAngle: 180, endAngle: 270)
            notchPath.line(to: NSPoint(x: notchRect.maxX - 13, y: notchRect.minY))
            notchPath.appendArc(
                withCenter: NSPoint(x: notchRect.maxX - 13, y: notchRect.minY + 13), radius: 13,
                startAngle: 270, endAngle: 360)
            notchPath.line(to: NSPoint(x: notchRect.maxX, y: notchRect.maxY))
            notchPath.close()
            notchPath.fill()
            context.cgContext.draw(image, in: CGRect(origin: .zero, size: size))
            NSGraphicsContext.restoreGraphicsState()
            let png = try #require(rep.representation(using: .png, properties: [:]))
            try png.write(to: directory.appendingPathComponent("\(name).png"))
        }
        try renderStripGlow(in: directory)
    }

    /// 펼친 도커(640×150, 14" 노치)의 검정 띠 테두리 빛. 도커 본체는 기본 Custom처럼 어두운 회색, 띠는 검정.
    @MainActor
    private func renderStripGlow(in directory: URL) throws {
        let size = CGSize(width: 640, height: 150)
        let strip = PressedStripShape(
            plateauHalfWidth: 185 / 2 + NotchGeometry.stripPlateauSideWidth, centerDepth: 32,
            edgeDepth: 0)
        let dock = NotchDockShape(
            topCornerRadius: NotchGeometry.dockFlareRadius,
            bottomCornerRadius: NotchGeometry.dockBottomRadius)
        for (name, palette, body) in [
            (
                "notch-glow-strip-colorful", NotchGlowPalette.colorful,
                NSColor(white: 0.12, alpha: 1)
            ),
            ("notch-glow-strip-chap-light", .chap, NSColor(white: 0.9, alpha: 1)),
        ] {
            let glow = GlowLayerView(
                style: .init(
                    palette: palette, lineWidth: 4, clipsOutsidePath: true, topFadeInset: 0)
            ) { rect in strip.path(in: rect).cgPath }
            glow.containerProvider = { rect in dock.path(in: rect).cgPath }
            glow.frame = NSRect(origin: .zero, size: size)
            let image = try #require(glow.snapshot())
            let scale: CGFloat = 2
            let rep = try #require(
                NSBitmapImageRep(
                    bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale),
                    pixelsHigh: Int(size.height * scale), bitsPerSample: 8, samplesPerPixel: 4,
                    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0,
                    bitsPerPixel: 0))
            let context = try #require(NSGraphicsContext(bitmapImageRep: rep))
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = context
            let cg = context.cgContext
            cg.scaleBy(x: scale, y: scale)
            NSColor(white: 0.5, alpha: 1).setFill()
            NSRect(origin: .zero, size: size).fill()
            // SwiftUI 좌표(위 원점)의 도형을 뒤집어 그린다.
            var flip = CGAffineTransform(translationX: 0, y: size.height).scaledBy(x: 1, y: -1)
            let bounds = CGRect(origin: .zero, size: size)
            if let path = dock.path(in: bounds).cgPath.copy(using: &flip) {
                cg.setFillColor(body.cgColor)
                cg.addPath(path)
                cg.fillPath()
            }
            if let path = strip.path(in: bounds).cgPath.copy(using: &flip) {
                cg.setFillColor(NSColor.black.cgColor)
                cg.addPath(path)
                cg.fillPath()
            }
            cg.draw(image, in: bounds)
            NSGraphicsContext.restoreGraphicsState()
            let png = try #require(rep.representation(using: .png, properties: [:]))
            try png.write(to: directory.appendingPathComponent("\(name).png"))
        }
    }

    /// Keep Awake 중앙 HUD(켜짐·꺼짐) 모습을 PNG로 남긴다. 물범이 파란 타일 위에서 읽히는지 본다.
    @Test(
        "render the Keep Awake HUD", .enabled(if: NotchRenderTool.outputDirectory != nil))
    @MainActor
    func renderKeepAwakeHUD() throws {
        let directory = URL(fileURLWithPath: try #require(NotchRenderTool.outputDirectory))
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for (name, focusOn, message) in [
            ("hud-focus-on", true, "Keep Awake · 4 Hours"),
            ("hud-focus-off", false, "Keep Awake Off"),
            ("hud-timer-done", true, TimerPolicy.finishedMessage),
            ("hud-welcome-back", true, CoverScreensReturnPolicy.welcomeBack),
        ] {
            let view = KeepAwakeHUD.makeContentView(message: message, focusOn: focusOn)
            let rep = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
            view.cacheDisplay(in: view.bounds, to: rep)
            let png = try #require(rep.representation(using: .png, properties: [:]))
            try png.write(to: directory.appendingPathComponent("\(name).png"))
        }
    }

    /// Settings → General 화면(Cover Screens 단축키 줄 포함)을 그린다.
    @Test("render the General settings", .enabled(if: NotchRenderTool.outputDirectory != nil))
    func renderGeneralSettings() throws {
        let directory = URL(fileURLWithPath: try #require(Self.outputDirectory), isDirectory: true)
        let config = (try? ConfigStore().load(connectedDisplays: []).config) ?? .default
        let vm = SettingsViewModel(
            sites: config.sites, coverScreensShortcut: config.coverScreensShortcut)
        let view = GeneralSettingsView(vm: vm, updateController: UpdateController(), onSave: {})
            .frame(width: 600, height: 720)
            .environment(\.colorScheme, .light)
        try Self.renderPNG(view).write(to: directory.appendingPathComponent("settings-general.png"))
    }

    /// 메뉴 막대의 물범 아이콘을 밝은·어두운 막대 위에서 크게 그린다. 템플릿 이미지라 macOS가 하듯
    /// 밝은 막대에는 검정, 어두운 막대에는 흰색으로 칠해 본다.
    @Test("render the seal status bar icon", .enabled(if: NotchRenderTool.outputDirectory != nil))
    @MainActor
    func renderSealStatusIcon() throws {
        let directory = URL(fileURLWithPath: try #require(Self.outputDirectory), isDirectory: true)
        for (template, file) in [
            (AppDelegate.sealStatusBarImage(pose: .rest), "status-seal.png"),
            (AppDelegate.sealStatusBarImage(pose: .tailUp), "status-seal-hop.png"),
            (AppDelegate.warningSealStatusBarImage, "status-seal-warning.png"),
        ] {
            #expect(template.isTemplate)
            // 실제 메뉴 막대처럼 Retina(2배)로 한 번 그린 뒤, 그 픽셀을 그대로 크게 늘려 보여 준다.
            let retina = try #require(
                NSBitmapImageRep(
                    bitmapDataPlanes: nil, pixelsWide: Int(template.size.width) * 2,
                    pixelsHigh: Int(template.size.height) * 2, bitsPerSample: 8, samplesPerPixel: 4,
                    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0,
                    bitsPerPixel: 0))
            retina.size = template.size
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: retina)
            template.draw(in: NSRect(origin: .zero, size: template.size))
            NSGraphicsContext.restoreGraphicsState()
            let icon = NSImage(size: template.size)
            icon.addRepresentation(retina)
            let scale: CGFloat = 8
            let size = NSSize(
                width: 2 * icon.size.width * scale + 3 * 16, height: icon.size.height * scale + 32)
            let rep = try #require(
                NSBitmapImageRep(
                    bitmapDataPlanes: nil, pixelsWide: Int(size.width),
                    pixelsHigh: Int(size.height),
                    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
            NSGraphicsContext.current?.imageInterpolation = .none
            for (index, (bar, ink)) in [
                (NSColor(white: 0.93, alpha: 1), NSColor.black),
                (NSColor(white: 0.12, alpha: 1), NSColor.white),
            ].enumerated() {
                let x = 16 + CGFloat(index) * (icon.size.width * scale + 16)
                let frame = NSRect(
                    x: x, y: 16, width: icon.size.width * scale, height: icon.size.height * scale)
                bar.setFill()
                frame.insetBy(dx: -8, dy: -8).fill()
                // 템플릿을 한 색으로 칠한다: 이미지 모양을 마스크로 쓰고 그 위를 잉크로 덮는다.
                let tinted = NSImage(size: icon.size, flipped: false) { rect in
                    icon.draw(in: rect)
                    ink.set()
                    rect.fill(using: .sourceAtop)
                    return true
                }
                tinted.draw(in: frame)
            }
            NSGraphicsContext.restoreGraphicsState()
            let png = try #require(rep.representation(using: .png, properties: [:]))
            try png.write(to: directory.appendingPathComponent(file))
        }
    }

    /// 보조 화면 가림막(꼬리를 까딱하는 물범)을 그려 남긴다.
    @Test("render the companion seal", .enabled(if: NotchRenderTool.outputDirectory != nil))
    @MainActor
    func renderCompanion() throws {
        let directory = URL(fileURLWithPath: try #require(Self.outputDirectory), isDirectory: true)
        let view = CoverScreensCompanionView(start: CGPoint(x: 0.5, y: 0.5))
            .frame(width: 1600, height: 900)
        try Self.renderPNG(view).write(to: directory.appendingPathComponent("cover-companion.png"))
    }

    /// 항목 설정 화면 전체(크기 프리셋 격자 포함)를 그린다. 세로형 Tall을 고른 상태다.
    @Test("render the size preset grid", .enabled(if: NotchRenderTool.outputDirectory != nil))
    func renderSizePresetGrid() throws {
        let directory = URL(fileURLWithPath: try #require(Self.outputDirectory), isDirectory: true)
        for (name, scheme, preset) in [
            ("settings-size-presets-light", ColorScheme.light, WindowSizePresets.tall.id),
            ("settings-size-presets-dark", ColorScheme.dark, WindowSizePresets.tall.id),
            ("settings-size-presets-custom", ColorScheme.light, nil),
        ] as [(String, ColorScheme, String?)] {
            // 최소 설정창(720) Launchers 패널 폭: 720 - sidebar 210 - divider 1.
            let view = SizePresetPreview(presetID: preset)
                .frame(width: 509, height: 560)
                .background(DS.surfaceBg)
                .environment(\.colorScheme, scheme)
            try Self.renderPNG(view).write(to: directory.appendingPathComponent("\(name).png"))
        }
    }

    private struct SizePresetPreview: View {
        @State private var site: Site

        init(presetID: String?) {
            _site = State(
                initialValue: Site(
                    name: "Notes", url: "https://notes.example.com", width: 600, height: 800,
                    windowSizePreset: presetID))
        }

        var body: some View {
            SiteConfigView(
                site: $site, quickNoteShortcut: nil,
                coverScreensShortcut: nil)
        }
    }

    /// Settings → Tools 화면을 그린다.
    @Test("render the Tools settings", .enabled(if: NotchRenderTool.outputDirectory != nil))
    func renderToolsSettings() throws {
        let directory = URL(fileURLWithPath: try #require(Self.outputDirectory), isDirectory: true)
        let config = (try? ConfigStore().load(connectedDisplays: []).config) ?? .default
        let vm = SettingsViewModel(
            sites: config.sites, notchQuickNoteShortcut: config.notchQuickNoteShortcut,
            coverScreensShortcut: config.coverScreensShortcut)
        let view = ToolsSettingsView(vm: vm, onSave: {})
            .frame(width: 600, height: 760)
            .environment(\.colorScheme, .light)
        try Self.renderPNG(view).write(to: directory.appendingPathComponent("settings-tools.png"))
    }

    /// Cover Screens 가림막 모습을 PNG로 남긴다. 검정 위에서 물범·시간·안내가 읽히는지 본다.
    @Test("render the Cover Screens cover", .enabled(if: NotchRenderTool.outputDirectory != nil))
    @MainActor
    func renderCoverScreens() throws {
        let directory = URL(fileURLWithPath: try #require(NotchRenderTool.outputDirectory))
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let view = CoverScreensView(
            showsClock: true, hint: CoverScreensPolicy.hint, message: "Back in 10 minutes"
        )
        .frame(width: 900, height: 560)
        let png = try Self.renderPNG(view)
        try png.write(to: directory.appendingPathComponent("cover-screens.png"))
    }

    /// 선반을 접고 펼 때 도커가 SwiftUI로 잰 크기를 컨트롤러에 알리는지 확인한다.
    /// 실제 앱처럼 창 안에 올린 뒤 접고, 보고된 폭이 줄었다 돌아오는지 본다.
    @Test(
        "folding shelves reports a narrower dock size and returns when unfolded",
        .enabled(if: NotchRenderTool.outputDirectory != nil))
    func collapseReportsSize() throws {
        let config = (try? ConfigStore().load(connectedDisplays: []).config) ?? .default
        // 여섯 칸을 모두 채워 도커가 최소 폭보다 넉넉히 넓게 만든다. 최소 폭에 걸리면 접어도 줄어들 수 없다.
        let slots = NotchSlotContent.slots(
            widgets: [.screenshots, .downloads, .launchers, .apps, .awake, .todo],
            sites: config.sites)
        // 선반이 비면 Screenshots가 저절로 접혀 "펼친 상태"가 아니게 된다. 파일이 있는 상태로 고정한다.
        ScreenshotShelf.previewOverride = [URL(fileURLWithPath: "/tmp/chap-shot.png")]
        DownloadsShelf.previewOverride = [URL(fileURLWithPath: "/tmp/chap-download.pdf")]
        defer {
            ScreenshotShelf.previewOverride = nil
            DownloadsShelf.previewOverride = nil
        }
        let reveal = NotchRevealModel()
        reveal.revealed = true
        var reported: [CGSize] = []
        let panel = NotchLauncherPanelView(
            minWidth: NotchLauncherPolicy.dockMinWidth(notchWidth: 185), topInset: 32,
            stripPlateauHalfWidth: 92.5 + 110, awakeSessionEnd: nil, style: .glass,
            slots: slots, showsMirror: true, showsNote: true,
            onLaunch: { _ in }, onContentSizeChange: { reported.append($0) }, reveal: reveal)
        let hosting = NSHostingView(rootView: panel)
        hosting.safeAreaRegions = []
        let size = hosting.fittingSize
        let window = NSWindow(
            contentRect: CGRect(x: -10_000, y: -10_000, width: size.width, height: size.height),
            styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = hosting
        window.orderFrontRegardless()
        defer { window.orderOut(nil) }
        func settle() { RunLoop.main.run(until: Date().addingTimeInterval(0.3)) }

        settle()
        let normal = try #require(reported.last)
        reveal.collapsedWidgets = [.screenshots, .downloads]
        settle()
        let folded = try #require(reported.last)
        reveal.collapsedWidgets = []
        settle()
        let back = try #require(reported.last)

        #expect(folded.width < normal.width, "normal \(normal) folded \(folded)")
        #expect(back.width == normal.width, "normal \(normal) back \(back)")
    }

    /// 실제 앱처럼 Drop 파일 목록이 창을 연 뒤에 비동기로 채워질 때, 도커가 창 크기에 눌리지
    /// 않은 본래 높이를 보고하는지 확인한다 (눌린 높이를 보고하면 창이 커지지 않아 줄이 겹친다).
    @Test(
        "late-loading Drop files report the dock's natural height, not the window's",
        .enabled(if: NotchRenderTool.outputDirectory != nil))
    func lateDropFilesReportNaturalHeight() async throws {
        let config = (try? ConfigStore().load(connectedDisplays: []).config) ?? .default
        let slots = NotchSlotContent.slots(widgets: config.notchWidgets, sites: config.sites)
        let hasDropFiles =
            !(try FileManager.default.contentsOfDirectory(
                at: ChapDrop.directory(), includingPropertiesForKeys: nil
            ).filter { !$0.lastPathComponent.hasPrefix(".") }.isEmpty)
        // 재현에는 Drop 파일이 하나 이상 필요하다. 비어 있으면 확인할 수 없으니 건너뛴다.
        guard hasDropFiles else { return }
        ChapDrop.previewOverride = nil
        ScreenshotShelf.previewOverride = nil
        let reveal = NotchRevealModel()
        reveal.revealed = true
        var reported: [CGSize] = []
        let panel = NotchLauncherPanelView(
            minWidth: NotchLauncherPolicy.dockMinWidth(notchWidth: 185), topInset: 32,
            stripPlateauHalfWidth: 92.5 + 110, awakeSessionEnd: nil, style: .glass,
            slots: slots, showsMirror: true, showsNote: true,
            onLaunch: { _ in }, onContentSizeChange: { reported.append($0) }, reveal: reveal)
        let hosting = NSHostingView(rootView: panel)
        hosting.safeAreaRegions = []
        // 앱과 같이: 파일이 아직 없을 때 잰 크기로 창을 만든다.
        let initial = hosting.fittingSize
        let window = NSWindow(
            contentRect: CGRect(
                x: -10_000, y: -10_000, width: initial.width, height: initial.height),
            styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = hosting
        window.orderFrontRegardless()
        defer { window.orderOut(nil) }
        // 메인 액터를 양보해야 메인 큐 completion(Drop 목록)이 실행된다.
        try await Task.sleep(for: .milliseconds(900))

        var direct: [URL] = []
        ChapDrop.recentFilesAsync(limit: DropPolicy.maxDockItems) { direct = $0 }
        try await Task.sleep(for: .milliseconds(400))
        let after = hosting.fittingSize
        let last = try #require(reported.last)
        #expect(
            last.height > initial.height + 20,
            "initial \(initial) after \(after) direct \(direct.count) reported \(reported)")
    }

    /// 이미 창에 올라간 hosting 뷰를 그대로 비트맵으로 그린다.
    static func bitmapPNG(of hosting: NSView) throws -> Data {
        hosting.displayIfNeeded()
        let rep = try #require(hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds))
        hosting.cacheDisplay(in: hosting.bounds, to: rep)
        return try #require(rep.representation(using: .png, properties: [:]))
    }

    static func renderPNG<V: View>(_ view: V) throws -> Data {
        let hosting = NSHostingView(rootView: view)
        hosting.safeAreaRegions = []
        let size = hosting.fittingSize
        hosting.frame = CGRect(origin: .zero, size: size)
        let window = NSWindow(
            contentRect: CGRect(x: -10_000, y: -10_000, width: size.width, height: size.height),
            styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = hosting
        window.orderFrontRegardless()
        defer { window.orderOut(nil) }
        hosting.layoutSubtreeIfNeeded()
        // SwiftUI가 한 번 그릴 시간을 준다.
        RunLoop.main.run(until: Date().addingTimeInterval(0.4))
        hosting.displayIfNeeded()
        let scale: CGFloat = 2
        let rep = try #require(
            NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale),
                pixelsHigh: Int(size.height * scale), bitsPerSample: 8, samplesPerPixel: 4,
                hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                bytesPerRow: 0, bitsPerPixel: 0))
        rep.size = size
        let context = try #require(NSGraphicsContext(bitmapImageRep: rep))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        let cg = context.cgContext
        cg.translateBy(x: 0, y: size.height)
        cg.scaleBy(x: 1, y: -1)
        try #require(hosting.layer).render(in: cg)
        NSGraphicsContext.restoreGraphicsState()
        return try #require(rep.representation(using: .png, properties: [:]))
    }
}

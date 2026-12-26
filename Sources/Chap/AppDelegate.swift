import Cocoa
import SwiftUI
import os

class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    var statusItem: NSStatusItem!
    let keepAwake = KeepAwakeController()
    /// 카운트다운 타이머. 메모리에만 있고 Keep Awake와 따로 돈다.
    let chapTimer = ChapTimerController()
    weak var timerMenuItem: NSMenuItem?
    var focusObservers: [NSObjectProtocol] = []
    let notchLauncher = NotchLauncherController()
    /// Settings → Trackpad 가장자리 음량·밝기. 기본은 꺼짐.
    let trackpadEdges = TrackpadEdgeController()
    /// 노치 양옆으로 잠깐 펼쳐지는 알림(음량·밝기, 전원, 새 스크린샷, 다운로드 완료).
    let notchActivity = NotchActivityController()
    /// 전원 연결·분리 감지(노치 활동 Charging).
    let powerWatcher = PowerSourceWatcher()
    /// 메뉴 막대 물범이 CPU에 따라 꼬리를 흔드는 애니메이션(설정에서 켠 경우만 돈다).
    let sealAnimator = StatusSealAnimator()
    var screenParametersObserver: NSObjectProtocol?
    var pendingScreenRefresh: DispatchWorkItem?
    weak var keepAwakeMenuItem: NSMenuItem?
    var config: Config = Config(sites: []) {
        // 대표 색은 화면 곳곳(DS.accent)에서 읽으므로 config가 바뀌는 모든 길에서 한곳에 맞춘다.
        didSet { DS.accentChoice = config.accentColor }
    }
    let configPath = Defaults.configPath
    let configStore = ConfigStore()
    var settingsWindow: NSWindow?
    /// Notch Glow: 새 스크린샷·다운로드를 지켜보는 폴더.
    var screenshotFolderWatcher: FolderChangeWatcher?
    var downloadsFolderWatcher: FolderChangeWatcher?
    /// Notch Glow 정각 빛: 다음 정각 타이머와, 시계·시간대 변경·깨어남 관찰.
    var hourlyGlowTimer: DispatchSourceTimer?
    var hourlyGlowObservers: [NSObjectProtocol] = []
    var hourlyGlowWakeObserver: NSObjectProtocol?
    /// Settings 창 툴바(탭·도구). 창이 닫히면 함께 놓는다.
    var settingsToolbar: SettingsToolbarController?
    var qaWindow: NSWindow?
    var welcomeWindow: NSWindow?
    var settingsVM: SettingsViewModel?
    let globalHotKeyManager = GlobalHotKeyManager()
    /// Cover Screens 가림막. 상태는 메모리에만 있고 Keep Awake와 독립이다.
    let coverScreensController = CoverScreensController()
    let updateController = UpdateController()
    lazy var accessibilityController = AccessibilityStateController(
        suppressesInteractivePrompts: isRunningTests)
    var menuRebuildGate = MenuRebuildGate()
    var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
            || NSClassFromString("XCTestCase") != nil
    }

    // MARK: - Managed windows (Settings / QA / Welcome)

    /// Settings/QA/Welcome 공용 관리 창 생성. delegate 연결과 재사용 가능 설정까지 담당.
    func makeManagedWindow(
        title: String, contentSize: NSSize, styleMask: NSWindow.StyleMask,
        minSize: NSSize? = nil
    ) -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: EmptyView()))
        window.title = title
        window.styleMask = styleMask
        window.isReleasedWhenClosed = false
        window.setContentSize(contentSize)
        if let minSize { window.minSize = minSize }
        window.delegate = self
        return window
    }

    /// 관리 창을 앞으로 가져오고 Dock 아이콘을 활성화(.regular)한다.
    func presentManagedWindow(_ window: NSWindow) {
        window.makeKeyAndOrderFront(nil)
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: - Site opening

    @objc func openSite(_ sender: NSMenuItem) {
        let index = sender.tag
        guard index >= 0, index < config.sites.count else { return }
        launchSite(config.sites[index])
    }

    func launchSite(_ site: Site) {
        let needsAccessibility = site.launchType == .url || site.launchType == .app
        accessibilityController.refresh(reason: "launch", showAlert: needsAccessibility)

        var guideToken: Int?
        if config.showGuideWindow, site.launchType == .url, let screen = targetScreen(for: site) {
            let bounds = centeredBounds(for: site, on: screen)
            guideToken = GuideWindow.show(bounds: bounds)
        }

        switch site.launchType {
        case .url:
            ChromeLauncher.launch(
                site,
                onComplete: {
                    if let token = guideToken { GuideWindow.dismiss(token) }
                },
                onPlaced: { [weak self] in self?.flashNotchGlow(.snap) })
        case .app:
            AppLauncher.launch(site, onPlaced: { [weak self] in self?.flashNotchGlow(.snap) })
        case .finder:
            guard let path = site.folderPath, !path.isEmpty else {
                Log.launcher.error("No folder path configured for \(site.name, privacy: .private)")
                LauncherUtils.showAlert(message: "No folder path configured for \"\(site.name)\".")
                return
            }
            let expandedPath = NSString(string: path).expandingTildeInPath
            guard FileManager.default.fileExists(atPath: expandedPath) else {
                Log.launcher.error("Folder not found: \(expandedPath, privacy: .private)")
                LauncherUtils.showAlert(message: "Folder not found: \(path)")
                return
            }
            guard let screen = targetScreen(for: site) else {
                // 사용 가능한 화면이 없으면 리사이즈 없이 폴더만 연다
                NSWorkspace.shared.open(URL(fileURLWithPath: expandedPath))
                return
            }
            let bounds = centeredBounds(for: site, on: screen)
            FinderLauncher.openAndResize(
                path: expandedPath, bounds: (bounds.left, bounds.top, bounds.right, bounds.bottom),
                onPlaced: { [weak self] in self?.flashNotchGlow(.snap) })
        }
    }
}

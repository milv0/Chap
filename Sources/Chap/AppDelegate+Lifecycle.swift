import Cocoa
import ServiceManagement
import SwiftUI
import os

// MARK: - App lifecycle, windows, termination, login item

extension AppDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        migrateConfigIfNeeded()
        copyDefaultConfigIfNeeded()
        loadConfig()
        stripLegacyConfigFields()
        applyLoginItem(enabled: config.launchAtLogin)
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: 28)
        if let button = statusItem.button {
            button.alignment = .center
            button.imagePosition = .imageOnly
            button.imageScaling = .scaleProportionallyDown
            button.image = statusIconImage(accessible: true)
        }
        refreshStatusIcon(accessible: true)
        keepAwake.onEvent = { [weak self] event in
            DispatchQueue.main.async { self?.handleKeepAwakeEvent(event) }
        }
        chapTimer.onEvent = { [weak self] event in self?.handleTimerEvent(event) }
        ChromeLauncher.configureWindowReuse(sites: config.sites)
        buildMenu()
        configureGlobalHotKeys()
        refreshNotchLauncher()
        refreshTrackpadEdges()
        // 노치 Keep Awake 위젯이 Keep Awake 세션을 켜고 끈다 (메뉴와 같은 세션).
        focusObservers = [
            NotificationCenter.default.addObserver(
                forName: NotchFocusView.activateRequest, object: nil, queue: .main
            ) { [weak self] note in
                guard let duration = note.object as? TimeInterval,
                    let preset = KeepAwakePolicy.focusPreset(forRequestedDuration: duration)
                else { return }
                self?.keepAwake.activate(preset: preset)
            },
            NotificationCenter.default.addObserver(
                forName: NotchFocusView.deactivateRequest, object: nil, queue: .main
            ) { [weak self] _ in
                self?.keepAwake.deactivate()
            },
            // 노치 Keep Awake 칸의 Timer 모드: 메뉴 Timer와 같은 타이머를 켜고 끈다.
            NotificationCenter.default.addObserver(
                forName: NotchFocusView.timerStartRequest, object: nil, queue: .main
            ) { [weak self] note in
                guard let length = note.object as? TimeInterval else { return }
                self?.chapTimer.start(length: length)
            },
            NotificationCenter.default.addObserver(
                forName: NotchFocusView.timerStopRequest, object: nil, queue: .main
            ) { [weak self] _ in
                self?.chapTimer.stop()
            },
            // 노치 띠의 Cover Screens 아이콘: 메뉴바 항목과 같은 경로로 가림막을 친다.
            NotificationCenter.default.addObserver(
                forName: NotchCoverScreensStripButton.request, object: nil, queue: .main
            ) { [weak self] _ in
                guard let self, !self.coverScreensController.isOn else { return }
                self.toggleCoverScreens()
            },
            // Cover Screens가 켜지거나 걷히면 메뉴 문구를 바꾼다 (스스로 걷히는 비상 해제 포함).
            NotificationCenter.default.addObserver(
                forName: CoverScreensController.didChangeNotification, object: nil, queue: .main
            ) { [weak self] _ in
                self?.buildMenu()
                self?.showWelcomeBackAfterCoverScreens()
            },
            // 선반 제목: Standard 크기로 커서 화면 가운데에 폴더를 연다.
            NotificationCenter.default.addObserver(
                forName: NotchShelfFolder.openRequest, object: nil, queue: .main
            ) { [weak self] note in
                guard let url = note.object as? URL else { return }
                let name = note.userInfo?["name"] as? String ?? url.lastPathComponent
                self?.launchSite(ShelfFolderLaunch.site(name: name, folderPath: url.path))
            },
        ]
        // 해상도·배치·외장 모니터·clamshell 변경 시 노치 창 프레임을 재계산한다.
        screenParametersObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil, queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            self.pendingScreenRefresh?.cancel()
            let work = DispatchWorkItem { [weak self] in self?.refreshNotchLauncher() }
            self.pendingScreenRefresh = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: work)
        }
        accessibilityController.onAccessibleChanged = { [weak self] accessible in
            self?.updateStatusIcon(accessible: accessible)
        }
        accessibilityController.start()

        let guideDisabled = UserDefaults.standard.bool(forKey: "guideDisabled")
        if !guideDisabled {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.showWelcomeWindow()
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        // 메모를 쓰던 중 종료해도 마지막 입력이 남도록 대기 중인 저장을 끝까지 쓴다.
        NotificationCenter.default.post(name: NotchQuickNoteView.flushRequest, object: nil)
        NotchQuickNoteView.drainPendingSaves()
        globalHotKeyManager.stop()
        trackpadEdges.stop()
        pendingScreenRefresh?.cancel()
        pendingScreenRefresh = nil
        if let screenParametersObserver {
            NotificationCenter.default.removeObserver(screenParametersObserver)
            self.screenParametersObserver = nil
        }
        focusObservers.forEach { NotificationCenter.default.removeObserver($0) }
        focusObservers = []
        hourlyGlowTimer?.cancel()
        hourlyGlowTimer = nil
        stopHourlyGlowObservers()
        notchLauncher.tearDown()
    }

    // MARK: - Welcome window

    func showWelcomeWindow() {
        let window = makeManagedWindow(
            title: "", contentSize: NSSize(width: 420, height: 480),
            styleMask: [.titled, .closable])
        window.titlebarAppearsTransparent = true
        // [weak window] 캡처로 window → view → closure → window 순환 참조 방지
        let welcomeView = WelcomeView(
            onOpenSettings: { [weak self] in
                self?.openSettings()
            },
            onOpenAccessibilitySettings: { [weak self] in
                self?.accessibilityController.openAccessibilitySettings()
            },
            onClose: { [weak window] in
                window?.close()
            })
        window.contentViewController = NSHostingController(rootView: welcomeView)
        window.center()
        presentManagedWindow(window)
        welcomeWindow = window
        // TestFlight sandbox build에서는 launch 직전 accessory 상태에서 요청한 AX prompt가
        // 사용자에게 보이지 않을 수 있다. Welcome 창이 key가 된 뒤에 요청한다.
        DispatchQueue.main.async { [weak self, weak window] in
            guard let self, window?.isVisible == true else { return }
            self.accessibilityController.requestSystemPromptAfterOnboarding()
        }
    }

    // MARK: - Settings

    @objc func openSettings() {
        showSettings(focusing: nil)
    }

    /// 설정창을 열고, 타입이 주어지면 Launchers 탭에서 그 타입의 첫 항목을 선택한다.
    func showSettings(focusing launchType: LaunchType?) {
        defer {
            if let launchType {
                // 새 창이면 SettingsView가 구독을 마친 다음 틱에 전달한다.
                DispatchQueue.main.async {
                    NotificationCenter.default.post(
                        name: SettingsView.focusLaunchType, object: launchType.rawValue)
                }
            }
        }
        accessibilityController.refresh(reason: "settings", showAlert: false)
        if let w = settingsWindow, w.isVisible {
            // 이미 열려 있어도 커서가 있는 화면 중앙으로 이동
            moveToCursorScreenCenter(w)
            w.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let vm = SettingsViewModel(config: config)
        vm.onSave = { [weak self] payload in
            guard let self = self else { return false }
            // Full config validation before saving
            let validationConfig = payload.config
            let result = validateConfig(validationConfig)
            if !result.isValid {
                let errorMessages = result.errors.map { issue in
                    "[\(issue.siteIndex + 1)] \(issue.message)"
                }.joined(separator: "\n")
                DispatchQueue.main.async {
                    let alert = NSAlert()
                    alert.messageText = "Cannot save settings"
                    alert.informativeText =
                        "Please fix the following errors:\n\n\(errorMessages)"
                    alert.alertStyle = .warning
                    alert.addButton(withTitle: "OK")
                    alert.runModal()
                }
                return false
            }
            var newConfig = validationConfig
            // 접힌 칸은 노치에서만 바꾸는 이 Mac의 표시 선택이라 설정 저장이 덮어쓰지 않는다.
            newConfig.notchCollapsedWidgets = self.config.notchCollapsedWidgets
            let previousMenu = MenuConfigurationSnapshot(sites: self.config.sites)
            let previousLoginSetting = self.config.launchAtLogin
            let previousOptionShortcutsEnabled = self.config.optionShortcutsEnabled
            let previousHiddenMenuLaunchTypes = self.config.hiddenMenuLaunchTypes
            let previousStatusBarSealCPU = self.config.statusBarSealCPU
            let previousAccentColor = self.config.accentColor
            let previousNotchPanelStyle = self.config.notchPanelStyle
            let previousNotchGlassAppearance = self.config.notchGlassAppearance
            let previousNotchPanelOpacity = self.config.notchPanelOpacity
            let previousNotchPanelColorHex = self.config.notchPanelColorHex
            let previousNotchWidgets = self.config.notchWidgets
            let previousNotchSystemBar = self.config.notchSystemBar
            let previousTrackpadEdges = self.config.trackpadEdges
            let previousNotchActivities = self.config.notchActivities
            let previousNotchMirrorEnabled = self.config.notchMirrorEnabled
            let previousNotchQuickNoteEnabled = self.config.notchQuickNoteEnabled
            let previousNotchCoverScreensEnabled = self.config.notchCoverScreensEnabled
            let previousNotchGlowEnabled = self.config.notchGlowEnabled
            let previousNotchGlowPalette = self.config.notchGlowPalette
            let previousNotchGlowArrivals = self.config.notchGlowArrivals
            let previousNotchGlowSnaps = self.config.notchGlowSnaps
            let previousNotchGlowHourly = self.config.notchGlowHourly
            let previousHotKeys = globalHotKeyRegistrations(
                for: self.config.sites,
                optionShortcutsEnabled: self.config.optionShortcutsEnabled,
                quickNoteKey: self.registeredQuickNoteKey,
                coverScreensKey: self.registeredCoverScreensKey,
                centerWindowKey: self.registeredCenterWindowKey)
            do {
                try self.configStore.save(newConfig)
            } catch {
                Log.config.error(
                    "Failed to save config: \(error.localizedDescription, privacy: .public)")
                LauncherUtils.showAlert(
                    message: "Failed to save settings",
                    info:
                        "설정을 \(self.configPath)에 저장하지 못했습니다.\n\nError: \(error.localizedDescription)"
                )
                return false
            }
            self.config = newConfig
            ChromeLauncher.configureWindowReuse(sites: newConfig.sites)
            if previousLoginSetting != newConfig.launchAtLogin {
                self.applyLoginItem(enabled: payload.launchAtLogin)
            }
            let accentChanged = previousAccentColor != newConfig.accentColor
            if previousStatusBarSealCPU != newConfig.statusBarSealCPU || accentChanged {
                self.refreshStatusIcon(accessible: self.accessibilityController.isAccessible)
            }
            let newMenu = MenuConfigurationSnapshot(sites: newConfig.sites)
            let newHotKeys = globalHotKeyRegistrations(
                for: newConfig.sites,
                optionShortcutsEnabled: newConfig.optionShortcutsEnabled,
                quickNoteKey: self.registeredQuickNoteKey,
                coverScreensKey: self.registeredCoverScreensKey,
                centerWindowKey: self.registeredCenterWindowKey)
            let hotKeysChanged = previousHotKeys != newHotKeys
            let menuChanged =
                previousMenu != newMenu
                || previousOptionShortcutsEnabled != newConfig.optionShortcutsEnabled
                || previousHiddenMenuLaunchTypes != newConfig.hiddenMenuLaunchTypes
                || hotKeysChanged || accentChanged
            let notchChanged =
                previousMenu != newMenu
                || previousOptionShortcutsEnabled != newConfig.optionShortcutsEnabled
                || previousHiddenMenuLaunchTypes != newConfig.hiddenMenuLaunchTypes
                || previousNotchPanelStyle != newConfig.notchPanelStyle
                || previousNotchGlassAppearance != newConfig.notchGlassAppearance
                || previousNotchPanelOpacity != newConfig.notchPanelOpacity
                || previousNotchPanelColorHex != newConfig.notchPanelColorHex
                || previousNotchWidgets != newConfig.notchWidgets
                || previousNotchSystemBar != newConfig.notchSystemBar
                || previousNotchMirrorEnabled != newConfig.notchMirrorEnabled
                || previousNotchQuickNoteEnabled != newConfig.notchQuickNoteEnabled
                || previousNotchCoverScreensEnabled != newConfig.notchCoverScreensEnabled
                || previousNotchGlowEnabled != newConfig.notchGlowEnabled
                || previousNotchGlowPalette != newConfig.notchGlowPalette
                || previousNotchGlowArrivals != newConfig.notchGlowArrivals
                || previousNotchGlowSnaps != newConfig.notchGlowSnaps
                || previousNotchGlowHourly != newConfig.notchGlowHourly
                || accentChanged
            DispatchQueue.main.async {
                // 대표 색이 바뀌면 열려 있던 도커·배지를 새 색으로 다시 그린다.
                if accentChanged { self.notchLauncher.tearDown() }
                if menuChanged { self.buildMenu() }
                if hotKeysChanged { self.configureGlobalHotKeys() }
                if notchChanged { self.refreshNotchLauncher() }
                if previousTrackpadEdges != newConfig.trackpadEdges { self.refreshTrackpadEdges() }
                if previousNotchActivities != newConfig.notchActivities {
                    self.refreshArrivalWatchers()
                    self.refreshPowerWatcher()
                }
            }
            return true
        }
        let navigation = SettingsNavigation()
        let settingsView = SettingsView(
            vm: vm,
            updateController: updateController,
            navigation: navigation
        )
        let window = makeManagedWindow(
            title: "Chap Settings",
            contentSize: NSSize(
                width: SettingsView.initialSize.width, height: SettingsView.initialSize.height),
            styleMask: [.titled, .closable, .resizable])
        window.contentViewController = SettingsHostingController(rootView: settingsView)
        // macOS 설정 창 표준 툴바: 탭 아이콘 위에 이름, 제목은 고른 탭 이름.
        let toolbar = SettingsToolbarController(navigation: navigation)
        toolbar.install(in: window)
        settingsToolbar = toolbar
        // 초기 frame을 가진 host를 설치한 뒤 AppKit 최소 크기를 설정한다.
        window.contentMinSize = NSSize(
            width: SettingsView.minimumSize.width, height: SettingsView.minimumSize.height)
        // 커서가 있는 화면 중앙에 표시
        moveToCursorScreenCenter(window)
        presentManagedWindow(window)
        settingsWindow = window
        settingsVM = vm
    }

    /// 윈도우를 커서가 있는 화면의 중앙으로 이동
    private func moveToCursorScreenCenter(_ window: NSWindow) {
        guard let screen = cursorScreen else { return }
        let frameSize = window.frame.size
        window.setFrameOrigin(
            NSPoint(
                x: screen.visibleFrame.midX - frameSize.width / 2,
                y: screen.visibleFrame.midY - frameSize.height / 2))
    }

    // MARK: - Window close

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard sender == settingsWindow else { return true }

        // Flush both launcher and Tools debounces before deciding whether anything is unsaved.
        settingsVM?.flushPendingSave()
        NotificationCenter.default.post(name: ToolsSettingsView.flushPendingSave, object: nil)
        guard let vm = settingsVM, vm.hasChanges else { return true }

        let alert = NSAlert()
        alert.messageText = "You have unsaved changes."
        alert.informativeText = "Changes will be lost if you close."
        alert.addButton(withTitle: "Close")
        alert.addButton(withTitle: "Cancel")
        let shouldClose = alert.runModal() == .alertFirstButtonReturn
        if shouldClose {
            NotificationCenter.default.post(
                name: ToolsSettingsView.discardPendingSave, object: nil)
        }
        return shouldClose
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        if window == settingsWindow {
            NotificationCenter.default.post(
                name: ToolsSettingsView.discardPendingSave, object: nil)
            settingsVM = nil
            settingsWindow = nil
            settingsToolbar = nil
        } else if window == qaWindow {
            qaWindow = nil
        } else if window == welcomeWindow {
            welcomeWindow = nil
        }
        // 모든 관리 창이 닫히면 accessory로 복원
        restoreAccessoryIfNeeded()
    }

    /// 모든 관리 창(Settings, QA, Welcome)이 닫혀 있을 때 activation policy를
    /// accessory로 복원하여 Dock 아이콘을 숨긴다.
    private func restoreAccessoryIfNeeded() {
        let hasVisibleWindow =
            (settingsWindow?.isVisible ?? false)
            || (qaWindow?.isVisible ?? false)
            || (welcomeWindow?.isVisible ?? false)
        if !hasVisibleWindow {
            NSApp.setActivationPolicy(.accessory)
        }
    }

    // MARK: - Termination

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        settingsVM?.flushPendingSave()
        NotificationCenter.default.post(name: ToolsSettingsView.flushPendingSave, object: nil)
        guard let vm = settingsVM, vm.hasChanges,
            let window = settingsWindow, window.isVisible
        else {
            return .terminateNow
        }
        let alert = NSAlert()
        alert.messageText = "You have unsaved settings."
        alert.informativeText = "Quit without saving?"
        alert.addButton(withTitle: "Quit")
        alert.addButton(withTitle: "Cancel")
        if alert.runModal() == .alertFirstButtonReturn {
            NotificationCenter.default.post(
                name: ToolsSettingsView.discardPendingSave, object: nil)
            return .terminateNow
        }
        return .terminateCancel
    }

    @objc func restartApp() {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        task.arguments = AppLifecycleSupport.restartTaskArguments(
            appPath: Bundle.main.bundlePath)
        do {
            try task.run()
            NSApp.terminate(nil)
        } catch {
            Log.app.error(
                "Failed to schedule app restart: \(error.localizedDescription, privacy: .public)")
            LauncherUtils.showAlert(
                message: "Failed to restart Chap", info: error.localizedDescription)
        }
    }

    @objc func uninstallApp() {
        let alert = NSAlert()
        alert.messageText = "Uninstall Chap?"
        alert.informativeText =
            "This will remove the app and settings.\n\nNote: Please manually remove Chap from\nSystem Settings → Privacy → Accessibility."
        alert.addButton(withTitle: "Uninstall")
        alert.addButton(withTitle: "Cancel")
        alert.alertStyle = .critical
        guard alert.runModal() == .alertFirstButtonReturn else { return }

        let appURL = URL(fileURLWithPath: Bundle.main.bundlePath)
        NSWorkspace.shared.recycle([appURL]) { [weak self] _, recycleError in
            DispatchQueue.main.async {
                guard let self else { return }
                guard recycleError == nil else {
                    let detail = recycleError?.localizedDescription ?? "Unknown error"
                    Log.app.error("Failed to move Chap to Trash: \(detail, privacy: .public)")
                    let failureAlert = NSAlert()
                    failureAlert.messageText = "Could not uninstall Chap"
                    failureAlert.informativeText =
                        "Chap was not moved to the Trash. Your settings were kept.\n\nError: \(detail)"
                    failureAlert.alertStyle = .warning
                    failureAlert.addButton(withTitle: "OK")
                    failureAlert.runModal()
                    return
                }

                // 앱이 휴지통으로 옮겨진 뒤에만 로그인 항목, 권한, 설정을 정리한다.
                self.applyLoginItem(enabled: false)
                self.resetAppleEventsPermission()
                // 2.22.3까지 Layouts 기능이 남긴 파일(예전 이름 Workspaces.json 포함)도 지운다.
                // 실패해도 나머지 정리는 이어 가고, 남은 파일은 안내에 적는다.
                let leftoverLayouts = Self.retiredLayoutFiles.filter {
                    FileManager.default.fileExists(atPath: $0.path)
                }
                leftoverLayouts.forEach { try? FileManager.default.removeItem(at: $0) }
                let leftoverList = leftoverLayouts.filter {
                    FileManager.default.fileExists(atPath: $0.path)
                }.map { "\n\($0.path)" }.joined()
                do {
                    try AppLifecycleSupport.removeConfigurationFiles(configPath: self.configPath)
                } catch {
                    Log.config.error(
                        "Failed to remove config during uninstall: \(error.localizedDescription, privacy: .public)"
                    )
                    let cleanupAlert = NSAlert()
                    cleanupAlert.messageText = "Chap moved to Trash"
                    cleanupAlert.informativeText =
                        "Some settings could not be removed. Delete these files manually:\n\(self.configPath)\n\(self.configPath).bak\(leftoverList)\n\nError: \(error.localizedDescription)"
                    cleanupAlert.alertStyle = .warning
                    cleanupAlert.addButton(withTitle: "OK")
                    cleanupAlert.runModal()
                }
                NSApp.terminate(nil)
            }
        }
    }

    /// 2.23에서 없앤 Layouts가 남겼을 수 있는 파일. 업그레이드한 Mac에만 있고, 삭제(Uninstall) 때만 지운다.
    private static var retiredLayoutFiles: [URL] {
        guard
            let support = FileManager.default.urls(
                for: .applicationSupportDirectory, in: .userDomainMask
            ).first
        else { return [] }
        let folder = support.appendingPathComponent("Chap", isDirectory: true)
        return ["Layouts.json", "Workspaces.json"].map { folder.appendingPathComponent($0) }
    }

    private func resetAppleEventsPermission() {
        let resetTask = Process()
        resetTask.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
        resetTask.arguments = [
            "reset", "AppleEvents", Bundle.main.bundleIdentifier ?? "com.mingyupark.Chap",
        ]
        do {
            try resetTask.run()
            resetTask.waitUntilExit()
            if resetTask.terminationStatus != 0 {
                Log.app.warning(
                    "AppleEvents permission reset exited with status \(resetTask.terminationStatus, privacy: .public)"
                )
            }
        } catch {
            Log.app.warning(
                "Failed to reset AppleEvents permission: \(error.localizedDescription, privacy: .public)"
            )
        }
    }

    @objc func quitApp() {
        let alert = NSAlert()
        alert.messageText = "Quit Chap?"
        alert.informativeText = KeepAwakePolicy.quitConfirmationInfo
        alert.alertStyle = .warning
        // 첫 버튼이 기본(Return) 동작이므로 안전한 Cancel을 먼저 둔다.
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Quit")
        alert.buttons.last?.hasDestructiveAction = true
        guard alert.runModal() == .alertSecondButtonReturn else { return }

        if keepAwake.isActive {
            keepAwake.deactivate()
        }
        NSApp.terminate(nil)
    }

    // MARK: - Login Item

    private func applyLoginItem(enabled: Bool) {
        let service = SMAppService.mainApp
        // 이미 목표 상태면 호출 생략. 특히 미등록 상태에서 unregister()는
        // 매 실행 throw하므로(정상 실행마다 로그 노이즈), status로 먼저 거른다.
        let isRegistered = service.status == .enabled
        guard enabled != isRegistered else { return }
        do {
            if enabled {
                try service.register()
            } else {
                try service.unregister()
            }
        } catch {
            Log.app.error(
                "Login item \(enabled ? "register" : "unregister", privacy: .public) failed: \(error.localizedDescription, privacy: .public)"
            )
        }
    }
}

extension AppDelegate {
    /// Settings → Trackpad 설정에 맞춰 가장자리 읽기를 켜거나 끈다. 테스트에서는 트랙패드를 열지 않는다.
    func refreshTrackpadEdges() {
        guard !isRunningTests else { return }
        trackpadEdges.apply(config.trackpadEdges)
    }
}

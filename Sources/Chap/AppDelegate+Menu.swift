import Cocoa
import SwiftUI

// MARK: - Menu, hotkeys, status item

extension AppDelegate {
    // NSMenuDelegate — 메뉴바 메뉴가 열릴 때 권한 재확인
    @objc func keepAwakeActivate(_ sender: NSMenuItem) {
        guard KeepAwakePolicy.presets.indices.contains(sender.tag) else { return }
        keepAwake.activate(preset: KeepAwakePolicy.presets[sender.tag])
    }

    @objc func keepAwakeTurnOff() {
        keepAwake.deactivate()
    }

    /// Keep Awake 상태 변화 피드백: 사운드 + 중앙 물범 HUD + 메뉴 재구성.
    func handleKeepAwakeEvent(_ event: KeepAwakeController.Event) {
        switch event {
        case .started(let presetTitle):
            NSSound(named: "Purr")?.play()
            KeepAwakeHUD.show(
                message: KeepAwakePolicy.hudMessage(startedPresetTitle: presetTitle),
                focusOn: true)
            flashNotchGlow(.started)
        case .ended:
            NSSound(named: "Pop")?.play()
            KeepAwakeHUD.show(
                message: KeepAwakePolicy.hudMessageEnded,
                focusOn: false)
            flashNotchGlow(.ended)
        case .expiredWhileAsleep:
            // 깨어난 직후라 사운드·HUD·노치 빛 없이 메뉴와 상태 아이콘만 되돌린다.
            break
        }
        buildMenu()
        updateStatusIcon(accessible: accessibilityController.isAccessible)
    }

    func menuWillOpen(_ menu: NSMenu) {
        guard menu === statusItem.menu else { return }
        menuRebuildGate.didOpen()
        accessibilityController.refresh(reason: "menu", showAlert: false)
        keepAwake.expireIfNeeded()
        keepAwakeMenuItem?.title = KeepAwakePolicy.menuTitle(
            sessionEnd: keepAwake.sessionEnd, now: Date())
        chapTimer.finishIfDue()
        timerMenuItem?.title = TimerPolicy.menuTitle(end: chapTimer.endDate, now: Date())
    }

    func menuDidClose(_ menu: NSMenu) {
        guard menu === statusItem.menu, menuRebuildGate.didClose() else { return }
        // AppKit의 닫힘 callback 안에서 menu를 교체하지 않는다.
        DispatchQueue.main.async { [weak self] in self?.buildMenu() }
    }

    /// 상태바 아이콘. 권한이 없으면 경고 배지 심볼, 있으면 사용자가 선택한 아이콘.
    /// Keep Awake 활성 중이면 선택된 아이콘을 테마 블루로 전환해 상태를 표시한다.
    func statusIconImage(accessible: Bool) -> NSImage? {
        statusIconImage(
            accessible: accessible,
            choice: config.statusBarIcon,
            keepAwakeActive: keepAwake.isActive, sealPose: sealAnimator.pose)
    }

    /// `choice`에 따라 상태바 아이콘을 결정한다. 권한이 없으면 항상 경고 심볼.
    /// `keepAwakeActive`는 두 아이콘 모두에 적용된다: Lightning은 심볼을 테마 블루로 렌더링하고,
    /// 물범은 템플릿 그림의 알파 마스크를 테마 블루로 틴트한다.
    func statusIconImage(
        accessible: Bool, choice: StatusBarIconChoice, keepAwakeActive: Bool = false,
        sealPose: ChapMascot.Pose = .rest
    ) -> NSImage? {
        guard accessible else {
            return Self.statusBarSymbolImage(
                name: "bolt.trianglebadge.exclamationmark",
                accessibilityDescription: "Chap – accessibility required")
        }
        switch choice {
        case .lightning:
            guard keepAwakeActive else {
                return Self.statusBarSymbolImage(
                    name: "bolt.fill", accessibilityDescription: "Chap")
            }
            return Self.accentStatusBarSymbolImage(
                name: "bolt.fill",
                accessibilityDescription: "Chap – Keep Awake active")
        case .seal:
            return Self.cachedSealStatusBarImage(pose: sealPose, tinted: keepAwakeActive)
        }
    }

    /// 물범 아이콘은 꼬리를 흔드는 동안 1초에 여러 번 바뀌므로 자세·색별로 한 번만 그려 둔다.
    private static var sealImageCache: [String: NSImage] = [:]

    static func cachedSealStatusBarImage(pose: ChapMascot.Pose, tinted: Bool) -> NSImage? {
        // 틴트는 대표 색을 따르므로 색도 키에 넣는다(색을 바꾸면 새로 그린다).
        let key = "\(pose)-\(tinted ? DS.accentHex : "template")"
        if let cached = sealImageCache[key] { return cached }
        let seal = rasterized(sealStatusBarImage(pose: pose))
        let image =
            tinted
            ? accentTintedStatusBarImage(seal, accessibilityDescription: "Chap – Keep Awake active")
                .map(rasterized)
            : seal
        sealImageCache[key] = image
        return image
    }

    /// 그리기 명령으로 만든 그림을 1배·2배 비트맵으로 미리 굽는다. 꼬리를 흔드는 동안 메뉴 막대는 1초에
    /// 여러 번 다시 그리므로, 매번 선을 다시 그리지 않고 비트맵을 옮기기만 하게 한다. 템플릿·설명은 그대로 둔다.
    static func rasterized(_ source: NSImage) -> NSImage {
        let image = NSImage(size: source.size)
        for scale in [1, 2] {
            guard
                let rep = NSBitmapImageRep(
                    bitmapDataPlanes: nil, pixelsWide: Int(source.size.width) * scale,
                    pixelsHigh: Int(source.size.height) * scale, bitsPerSample: 8,
                    samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
            else { continue }
            rep.size = source.size
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
            source.draw(in: NSRect(origin: .zero, size: source.size))
            NSGraphicsContext.restoreGraphicsState()
            image.addRepresentation(rep)
        }
        image.isTemplate = source.isTemplate
        image.accessibilityDescription = source.accessibilityDescription
        return image
    }

    /// 픽셀 물범 Chap 선 그림 템플릿 이미지(윤곽·눈·입만). 1pt = 1칸(24×12pt)을 26×22 캔버스 가운데에 그린다.
    /// 상태 항목 폭(28pt) 안에 들어가고, 템플릿이라 메뉴 막대 밝기를 따른다.
    ///
    /// 선 굵기: 한 칸은 Retina에서 2픽셀이라 선이 가늘다. 크기는 그대로 두고, 윤곽 칸마다 오른쪽·아래로
    /// 장치 픽셀 1개만큼 더 칠해 선을 3픽셀로 굵힌다. 늘리는 양이 정확히 1픽셀이라 경계가 픽셀에 맞아
    /// 흐려지지 않는다. 눈·입(`ChapMascot.menuBarFace`)은 2픽셀 그대로 둬 얼굴이 뭉치지 않게 하고,
    /// 대신 오른쪽·아래로 장치 픽셀 1개씩 옮긴다. 윤곽이 오른쪽·아래로 굵어진 만큼 얼굴이 왼쪽 위에 붙어 보이기 때문이다.
    /// 1배 화면에서는 반 칸을 칠하면 흐려지므로 늘리지 않는다.
    static func sealStatusBarImage(pose: ChapMascot.Pose = .rest) -> NSImage {
        let canvas = NSSize(width: 26, height: 22)
        let originX = (canvas.width - CGFloat(ChapMascot.width)) / 2
        // 들썩이는 프레임은 몸 전체를 위로 올린다(위가 0인 좌표라 빼면 올라간다).
        let lift = pose == .rest ? 0 : ChapMascot.menuBarHopLift
        let originY = ((canvas.height - CGFloat(ChapMascot.height)) / 2).rounded() - lift
        let image = NSImage(size: canvas, flipped: true) { _ in
            let scale = NSGraphicsContext.current?.cgContext.userSpaceToDeviceSpaceTransform.a ?? 1
            let extra: CGFloat = scale >= 2 ? 1 / scale : 0
            NSColor.black.setFill()
            for cell in ChapMascot.menuBarOutline(for: pose) {
                let isFace = ChapMascot.menuBarFace.contains([cell.x, cell.y])
                let grow = isFace ? 0 : extra
                // 얼굴은 굵히지 않고 굵어진 윤곽 쪽(오른쪽·아래)으로 같은 1픽셀만큼 옮긴다.
                // 그림은 위가 0인(flipped) 좌표라 +y가 아래다.
                let shift = isFace ? extra : 0
                NSRect(
                    x: originX + CGFloat(cell.x) + shift, y: originY + CGFloat(cell.y) + shift,
                    width: 1 + grow, height: 1 + grow
                ).fill()
            }
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Chap"
        return image
    }

    /// 앱 테마 색 (DS.accent와 동일). 사용자가 대표 색을 바꿀 수 있어 매번 읽는다.
    private static var accentColor: NSColor { DS.accentNSColor }

    /// `statusBarSymbolImage`와 동일한 geometry로, 색만 테마 블루로 고정한
    /// non-template 이미지를 만든다. 크기·baseline이 template 버전과 동일하도록
    /// SymbolConfiguration에 색을 먼저 합성한 뒤 그려서 착시 없는 전환을 보장한다.
    static func accentStatusBarSymbolImage(
        name: String, accessibilityDescription: String?
    ) -> NSImage? {
        let sizeConfig = NSImage.SymbolConfiguration(pointSize: 14, weight: .regular)
        let colorConfig = NSImage.SymbolConfiguration(paletteColors: [accentColor])
        let config = sizeConfig.applying(colorConfig)
        guard
            let symbol = NSImage(
                systemSymbolName: name,
                accessibilityDescription: accessibilityDescription)?
                .withSymbolConfiguration(config)
        else { return nil }
        symbol.isTemplate = false

        let canvas = NSSize(width: 22, height: 22)
        let image = NSImage(size: canvas)
        image.lockFocus()
        let rect = NSRect(
            x: (canvas.width - symbol.size.width) / 2,
            y: (canvas.height - symbol.size.height) / 2,
            width: symbol.size.width, height: symbol.size.height)
        symbol.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1)
        image.unlockFocus()
        image.isTemplate = false
        return image
    }

    /// Default PNG 아이콘의 알파 마스크를 테마 블루로 틴트한다.
    /// 원본과 동일한 22×22 canvas를 사용해 Keep Awake 시작/종료 시 geometry가 변하지 않는다.
    static func accentTintedStatusBarImage(
        _ source: NSImage, accessibilityDescription: String?
    ) -> NSImage? {
        let size = source.size
        guard size.width > 0, size.height > 0 else { return nil }

        let image = NSImage(size: size)
        image.lockFocus()
        source.draw(
            in: NSRect(origin: .zero, size: size), from: .zero, operation: .copy, fraction: 1)
        accentColor.setFill()
        NSRect(origin: .zero, size: size).fill(using: .sourceIn)
        image.unlockFocus()
        image.isTemplate = false
        image.accessibilityDescription = accessibilityDescription
        return image
    }

    /// 상태바에 사용할 SF Symbol 이미지를 고정된 geometry로 생성한다.
    /// 명시적 pointSize/weight + isTemplate + 22×22 캔버스로 첫 프레임부터
    /// 안정된 크기를 보장한다.
    static func statusBarSymbolImage(
        name: String, accessibilityDescription: String?
    ) -> NSImage? {
        let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .regular)
        guard
            let image = NSImage(
                systemSymbolName: name,
                accessibilityDescription: accessibilityDescription)?
                .withSymbolConfiguration(config)
        else { return nil }
        image.isTemplate = true
        image.size = NSSize(width: 22, height: 22)
        return image
    }

    func updateStatusIcon(accessible: Bool) {
        DispatchQueue.main.async { self.refreshStatusIcon(accessible: accessible) }
    }

    /// 상태 항목 그림을 지금 설정·상태에 맞추고, 물범 꼬리 흔들기를 켜거나 끈다.
    /// 물범 아이콘 + "CPU에 따라 흔들기" + 접근성 권한이 있을 때만 돈다(경고 아이콘이 늘 먼저다).
    func refreshStatusIcon(accessible: Bool) {
        let animates = accessible && config.statusBarIcon == .seal && config.statusBarSealCPU
        sealAnimator.onPose = { [weak self] _ in
            guard let self else { return }
            self.statusItem.button?.image = self.statusIconImage(
                accessible: self.accessibilityController.isAccessible)
        }
        sealAnimator.setRunning(animates && !isRunningTests)
        statusItem.button?.image = statusIconImage(accessible: accessible)
    }

    /// 메뉴 추적 중이면 교체하지 않고 닫힌 뒤 한 번만 다시 만든다.
    func buildMenu() {
        precondition(Thread.isMainThread)
        guard menuRebuildGate.request() else { return }
        buildMenuNow()
    }

    /// root 메뉴만 구성한다. 핫키·노치 창·Chrome 상태는 각 전용 갱신 경로가 맡는다.
    private func buildMenuNow() {
        let menu = NSMenu()
        // 목록 구성은 ChapCore 정책이 단독 기준이다. 노치 패널도 같은 정책을 쓴다.
        let sections = LauncherListPolicy.sections(
            sites: config.sites, hiddenLaunchTypes: config.hiddenMenuLaunchTypes)
        var addedSiteItem = false
        for (sectionIndex, section) in sections.enumerated() {
            // 타입마다 구분선 + 머리글(Sites·Apps·Finder). 종류는 머리글이 알려 주므로 줄마다 같은
            // 아이콘을 되풀이하지 않는다(노치 목록 칸과 같은 규칙). Apps만 줄마다 다른 실제 앱 아이콘을 둔다.
            if sectionIndex > 0 {
                menu.addItem(.separator())
            }
            menu.addItem(.sectionHeader(title: LauncherListPolicy.title(for: section.launchType)))
            for entry in section.entries {
                let site = entry.site
                let keyEquiv =
                    config.optionShortcutsEnabled ? site.shortcut?.lowercased() ?? "" : ""
                let item = NSMenuItem(
                    title: site.name, action: #selector(openSite(_:)), keyEquivalent: keyEquiv)
                if !keyEquiv.isEmpty {
                    item.keyEquivalentModifierMask = .option
                }
                if section.launchType == .app, let path = site.appPath {
                    setMenuAppIcon(item, appPath: path)
                }
                item.tag = entry.siteIndex
                item.target = self
                menu.addItem(item)
                addedSiteItem = true
            }
        }
        if addedSiteItem {
            menu.addItem(.separator())
        }

        // Keep Awake — 화면 잠자기 방지 세션 (세션 한정, config 미저장)
        let keepAwakeItem = NSMenuItem(
            title: KeepAwakePolicy.menuTitle(sessionEnd: keepAwake.sessionEnd, now: Date()),
            action: nil, keyEquivalent: "")
        keepAwakeItem.image = NSImage(
            systemSymbolName: "cup.and.saucer.fill",
            accessibilityDescription: "Keep Awake")
        let keepAwakeMenu = NSMenu()
        if keepAwake.isActive {
            let turnOff = NSMenuItem(
                title: "Turn Off", action: #selector(keepAwakeTurnOff), keyEquivalent: "")
            turnOff.target = self
            keepAwakeMenu.addItem(turnOff)
            keepAwakeMenu.addItem(.separator())
        }
        for (index, preset) in KeepAwakePolicy.presets.enumerated() {
            let presetItem = NSMenuItem(
                title: preset.title, action: #selector(keepAwakeActivate(_:)),
                keyEquivalent: "")
            presetItem.tag = index
            presetItem.target = self
            keepAwakeMenu.addItem(presetItem)
        }
        keepAwakeItem.submenu = keepAwakeMenu
        menu.addItem(keepAwakeItem)
        keepAwakeMenuItem = keepAwakeItem
        addTimerMenu(to: menu)

        // Cover Screens — 자리 비울 때 화면을 덮는 가림막 (Keep Awake와 독립, config 미저장)
        let coverScreens = NSMenuItem(
            title: coverScreensController.isOn
                ? CoverScreensPolicy.menuTitleOn : CoverScreensPolicy.menuTitleOff,
            action: #selector(toggleCoverScreens), keyEquivalent: "")
        coverScreens.image = NSImage(
            systemSymbolName: coverScreensController.isOn ? "lightbulb.fill" : "lightbulb.slash",
            accessibilityDescription: CoverScreensPolicy.menuTitleOff)
        coverScreens.target = self
        coverScreens.toolTip = CoverScreensPolicy.subtitle
        setOptionKey(registeredCoverScreensKey, on: coverScreens)
        menu.addItem(coverScreens)

        // Quick Note — 노치를 끈 Mac에서도 메뉴로 찾을 수 있게 둔다(⌥ 단축키와 같은 창).
        let quickNote = NSMenuItem(
            title: "Quick Note", action: #selector(openQuickNoteFromMenu), keyEquivalent: "")
        quickNote.image = NSImage(
            systemSymbolName: "note.text", accessibilityDescription: "Quick Note")
        quickNote.target = self
        setOptionKey(registeredQuickNoteKey, on: quickNote)
        menu.addItem(quickNote)

        // Center Window — 메뉴를 열어도 맨 앞 앱은 그대로라 그 앱의 창을 가운데로 옮긴다.
        let centerWindow = NSMenuItem(
            title: "Center Window", action: #selector(centerFrontWindow), keyEquivalent: "")
        centerWindow.image = NSImage(
            systemSymbolName: "macwindow", accessibilityDescription: "Center Window")
        centerWindow.target = self
        setOptionKey(registeredCenterWindowKey, on: centerWindow)
        menu.addItem(centerWindow)
        menu.addItem(.separator())

        // 앱 관리 묶음은 아이콘 없이 한 묶음으로 둔다(macOS 앱 메뉴 관례).
        let settings = NSMenuItem(
            title: "Settings…", action: #selector(openSettings), keyEquivalent: "")
        setOptionKey(",", on: settings)
        settings.target = self
        menu.addItem(settings)

        // Check for Updates — disabled when Sparkle configuration is incomplete
        let updateItem = NSMenuItem(
            title: "Check for Updates…",
            action: #selector(checkForUpdates(_:)),
            keyEquivalent: "")
        updateItem.target = self
        updateItem.isEnabled = updateController.canCheckForUpdates
        menu.addItem(updateItem)

        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit Chap", action: #selector(quitApp), keyEquivalent: "q")
        quit.keyEquivalentModifierMask = .command
        quit.target = self
        menu.addItem(quit)
        menu.delegate = self
        statusItem.menu = menu
    }

    /// 노치 런처를 최신 config로 동기화한다. 메뉴와 같은 목록 정책을 쓰므로
    /// 숨긴 섹션·순서가 항상 일치한다. 테스트에서는 창을 만들지 않는다.
    func refreshNotchLauncher() {
        guard !isRunningTests else { return }
        notchLauncher.slotsProvider = { [weak self] in
            guard let self else { return [] }
            return NotchSlotContent.slots(
                widgets: self.config.notchWidgets, sites: self.config.sites)
        }
        notchLauncher.mirrorEnabledProvider = { [weak self] in
            self?.config.notchMirrorEnabled ?? false
        }
        notchLauncher.quickNoteEnabledProvider = { [weak self] in
            self?.config.notchQuickNoteEnabled ?? false
        }
        notchLauncher.coverScreensEnabledProvider = { [weak self] in
            self?.config.notchCoverScreensEnabled ?? false
        }
        notchLauncher.systemBarProvider = { [weak self] in
            self?.config.notchSystemBar ?? false
        }
        notchLauncher.glowPaletteProvider = { [weak self] in
            guard let self, self.config.notchGlowEnabled else { return nil }
            return self.config.notchGlowPalette
        }
        notchLauncher.collapsedWidgetsProvider = { [weak self] in
            self?.config.notchCollapsedWidgets ?? []
        }
        notchLauncher.onCollapsedChange = { [weak self] widgets in
            self?.saveCollapsedWidgets(widgets)
        }
        notchLauncher.styleProvider = { [weak self] in
            self?.config.notchPanelStyle ?? .custom
        }
        notchLauncher.glassAppearanceProvider = { [weak self] in
            self?.config.notchGlassAppearance ?? .system
        }
        notchLauncher.glassMaterialProvider = { [weak self] in
            self?.config.notchGlassMaterial ?? .clear
        }
        notchLauncher.opacityProvider = { [weak self] in
            self?.config.notchPanelOpacity ?? Config.notchPanelOpacityDefault
        }
        notchLauncher.colorProvider = { [weak self] in
            self?.config.notchPanelColorHex ?? Config.notchPanelColorHexDefault
        }
        notchLauncher.awakeSessionEndProvider = { [weak self] in
            self?.keepAwake.sessionEnd
        }
        notchLauncher.onLaunch = { [weak self] index in
            guard let self, index >= 0, index < self.config.sites.count else { return }
            let site = self.config.sites[index]
            // 노치는 확장 런처: 단축키 없는 앱은 크기 조정 없이 그냥 연다.
            if LauncherListPolicy.resizesOnNotchLaunch(site) {
                self.launchSite(site)
            } else {
                AppLauncher.open(site)
            }
        }
        notchLauncher.timerEndProvider = { [weak self] in
            self?.chapTimer.endDate
        }
        // 가림막 아래에서 도커가 열리면 보이지 않는 채로 포커스를 가져간다 (노치 없는 Mac의 hover 포함).
        notchLauncher.isSuppressedProvider = { [weak self] in
            self?.coverScreensController.isOn ?? false
        }
        notchLauncher.onOpenSettings = { [weak self] type in
            self?.showSettings(focusing: type)
        }
        refreshArrivalWatchers()
        refreshHourlyGlow()
        notchLauncher.update(enabled: config.notchLauncherEnabled)
    }

    /// Quick Note 단축키로 실제 등록할 키 (예약키·사이트와 겹치지 않을 때만. 노치 상태와 무관).
    var registeredQuickNoteKey: String? {
        QuickNoteShortcutPolicy.registeredKey(
            shortcut: config.notchQuickNoteShortcut, sites: config.sites)
    }

    /// Cover Screens 단축키로 실제 등록할 키 (예약키·사이트·Quick Note와 겹치지 않을 때만).
    var registeredCoverScreensKey: String? {
        CoverScreensPolicy.registeredShortcut(
            config.coverScreensShortcut, sites: config.sites, quickNoteKey: registeredQuickNoteKey)
    }

    /// Center Window 단축키로 실제 등록할 키 (예약키·사이트·Quick Note·Cover Screens와 겹치지 않을 때만).
    var registeredCenterWindowKey: String? {
        CenterWindowPolicy.registeredKey(
            config.centerWindowShortcut, sites: config.sites,
            quickNoteKey: registeredQuickNoteKey, coverScreensKey: registeredCoverScreensKey)
    }

    func configureGlobalHotKeys() {
        guard !isRunningTests else { return }
        globalHotKeyManager.configure(
            sites: config.sites,
            optionShortcutsEnabled: config.optionShortcutsEnabled,
            quickNoteKey: registeredQuickNoteKey,
            coverScreensKey: registeredCoverScreensKey,
            centerWindowKey: registeredCenterWindowKey
        ) { [weak self] action in
            self?.handleGlobalHotKeyAction(action)
        }
    }

    private func handleGlobalHotKeyAction(_ action: GlobalHotKeyAction) {
        // 가림막이 떠 있는 동안은 아무것도 열지 않는다. 열린 창(메뉴·Quick Note·사이트)은 가림막
        // 아래에 숨어 보이지 않으면서 키 포커스만 가져간다.
        guard !coverScreensController.isOn else { return }
        switch action {
        case .openMenu:
            openStatusMenu()
        case .openSettings:
            openSettings()
        case .launchSite(let index):
            guard config.sites.indices.contains(index) else { return }
            launchSite(config.sites[index])
        case .openQuickNote:
            // 열려 있는 노치 도커가 창 자리(노치 아래)를 덮지 않게 먼저 접는다.
            NotificationCenter.default.post(
                name: NotchLauncherController.requestClose, object: nil)
            QuickNoteWindow.show()
        case .coverScreens:
            // 덮여 있는 동안에는 위에서 이미 돌아왔다. 걷는 것은 ⌥ 한 번(또는 10연타)이 맡는다.
            toggleCoverScreens()
        case .centerWindow:
            centerFrontWindow()
        }
    }

    /// 맨 앞 창을 지금 크기 그대로 마우스가 있는 화면 가운데로 옮긴다(Center Window, 기본 ⌥/).
    /// 손쉬운 사용 권한이 없으면 런처처럼 안내만 하고 아무것도 옮기지 않는다.
    @objc func centerFrontWindow() {
        accessibilityController.refresh(reason: "center window", showAlert: true)
        guard AccessibilityPermission.isTrusted, let screen = cursorScreen else { return }
        WindowCenterer.centerFrontWindow(on: screen) { [weak self] in
            self?.flashNotchGlow(.snap)
        }
    }

    /// 메뉴 항목에 전역 ⌥ 단축키를 표시한다. 실제로 등록되는 키일 때만(⌥ 단축키가 꺼져 있으면 표시하지 않는다).
    private func setOptionKey(_ key: String?, on item: NSMenuItem) {
        guard config.optionShortcutsEnabled, let key, !key.isEmpty else { return }
        item.keyEquivalent = key.lowercased()
        item.keyEquivalentModifierMask = .option
    }

    /// 메뉴 App 줄의 실제 앱 아이콘(16pt). 캐시에 있으면 바로, 없으면 다 읽은 뒤 그 줄에만 넣는다.
    /// 캐시 이미지는 노치와 함께 쓰므로 크기를 바꾼 사본을 쓴다.
    private func setMenuAppIcon(_ item: NSMenuItem, appPath: String) {
        func menuSized(_ icon: NSImage) -> NSImage? {
            guard let copy = icon.copy() as? NSImage else { return nil }
            copy.size = NSSize(width: 16, height: 16)
            return copy
        }
        if let cached = AppIconLoader.cachedIcon(forAppPath: appPath) {
            item.image = menuSized(cached)
            return
        }
        Task { @MainActor [weak item] in
            guard let icon = await AppIconLoader.icon(forAppPath: appPath) else { return }
            item?.image = menuSized(icon)
        }
    }

    @objc private func openQuickNoteFromMenu() {
        NotificationCenter.default.post(name: NotchLauncherController.requestClose, object: nil)
        QuickNoteWindow.show()
    }

    /// 가림막이 걷혔을 때(⌥ 탭이든 연타든) 화면 가운데에 "Welcome back"을 잠깐 띄운다. 켜질 때는 아무것도 하지 않는다.
    func showWelcomeBackAfterCoverScreens() {
        guard !coverScreensController.isOn else { return }
        KeepAwakeHUD.show(
            message: CoverScreensReturnPolicy.welcomeBack, focusOn: true, anyScreen: true)
    }

    @objc func toggleCoverScreens() {
        coverScreensController.messageProvider = { [weak self] in
            self?.config.coverScreensMessage
        }
        // 열린 도커는 먼저 접는다 (가림막 아래에 남아 포커스를 쥐지 않게).
        NotificationCenter.default.post(name: NotchLauncherController.requestClose, object: nil)
        coverScreensController.toggle()
    }

    private func openStatusMenu() {
        guard !menuRebuildGate.isTracking, let button = statusItem.button else { return }
        statusItem.menu?.popUp(positioning: nil, at: .zero, in: button)
        // AppKit은 보통 popUp 반환 전에 menuDidClose를 보낸다. 누락돼도 gate가 영구 잠기지 않게 복구한다.
        guard menuRebuildGate.isTracking else { return }
        let shouldBuild = menuRebuildGate.didClose()
        if shouldBuild { DispatchQueue.main.async { [weak self] in self?.buildMenu() } }
    }

    @objc func openQA() {
        if let w = qaWindow, w.isVisible {
            w.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        let window = makeManagedWindow(
            title: "Chap Q&A", contentSize: NSSize(width: 1120, height: 900),
            styleMask: [.titled, .closable, .resizable],
            minSize: NSSize(width: 400, height: 400))
        window.contentViewController = NSHostingController(rootView: QAView())
        window.center()
        presentManagedWindow(window)
        qaWindow = window
    }

    @objc func showAbout() {
        let alert = NSAlert()
        alert.messageText = "Chap"
        alert.informativeText =
            "Your chap in the menu bar — always close, never in the way.\n\n"
            + "Version \(Defaults.appVersion) · Made by Team Chap"
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    @objc func checkForUpdates(_ sender: Any?) {
        updateController.checkForUpdates(sender)
    }

    @objc func reportBug() {
        if let url = URL(string: "https://github.com/milv0/Chap/issues/new") {
            NSWorkspace.shared.open(url)
        }
    }
}

extension AppDelegate {
    /// 노치에서 접고 편 칸을 저장한다. 실패해도 이번 세션 표시는 그대로 두고 로그만 남긴다.
    func saveCollapsedWidgets(_ widgets: [NotchWidget]) {
        let normalized = NotchShoulderPolicy.normalized(widgets)
        guard normalized != config.notchCollapsedWidgets else { return }
        var updated = config
        updated.notchCollapsedWidgets = normalized
        do {
            try configStore.save(updated)
            config = updated
        } catch {
            Log.config.error(
                "Failed to save collapsed notch slots: \(error.localizedDescription, privacy: .public)"
            )
        }
    }
}

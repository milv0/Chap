import Cocoa

// MARK: - Notch Glow

extension AppDelegate {
    /// 노치를 한 번 빛낸다(Keep Awake·Timer 시작과 끝, Timer가 다 됨, 새 파일, 창이 제자리에 맞춰짐).
    /// Notch Glow·노치 런처가 켜져 있고 가림막이 없을 때만. 새 파일·창 맞춤은 각각 따로 끌 수 있다.
    /// 도커가 펼쳐져 있으면 도커가 노치를 덮으므로 도커 위쪽 검정 띠 테두리를 두르고, 접혀 있으면 노치와 옆 배지를 두른다.
    func flashNotchGlow(_ moment: NotchGlowMoment) {
        guard !isRunningTests, config.notchGlowEnabled, config.notchLauncherEnabled,
            !coverScreensController.isOn
        else { return }
        switch moment {
        case .arrival: guard config.notchGlowArrivals else { return }
        case .snap: guard config.notchGlowSnaps else { return }
        case .hourly: guard config.notchGlowHourly else { return }
        case .preview, .started, .ended, .timerFinished: break
        }
        // 노치 빛이라 노치가 있는 화면에서만(접힌 노치 빛과 같다).
        guard NotchLauncherController.notchScreen() != nil else { return }
        if notchLauncher.flashStripGlow(palette: config.notchGlowPalette, moment: moment) {
            return
        }
        NotchBeamFlash.show(
            palette: config.notchGlowPalette, moment: moment, around: notchLauncher.glowOutline())
    }

    // MARK: On the hour

    /// 정각 빛을 설정에 맞춰 예약하거나 멈춘다. 다음 정각 하나만 벽시계 기준(`wallDeadline`) 타이머로 잡아,
    /// 폴링 없이 잠자기·시계 변경을 건너도 정각에 맞춘다. 깨어나거나 시계·시간대가 바뀌면 다시 잡는다.
    /// `asyncAfter`는 한 시간 뒤 예약에 최대 1분까지 늦출 수 있어, 여유 1초인 타이머(Keep Awake 만료와 같다)를 쓴다.
    func refreshHourlyGlow() {
        guard !isRunningTests else { return }
        hourlyGlowTimer?.cancel()
        hourlyGlowTimer = nil
        let enabled =
            config.notchGlowEnabled && config.notchGlowHourly && config.notchLauncherEnabled
            && NotchLauncherController.notchScreen() != nil
        guard enabled else {
            stopHourlyGlowObservers()
            return
        }
        startHourlyGlowObservers()
        let now = Date()
        let target = NotchGlowPolicy.nextHour(after: now)
        let timer = DispatchSource.makeTimerSource(queue: .main)
        // wallDeadline은 시스템이 잠든 시간도 센다. 깨어났을 때 이미 지났으면 곧바로 실행된다.
        timer.schedule(
            wallDeadline: .now() + max(0, target.timeIntervalSince(now)), leeway: .seconds(1))
        timer.setEventHandler { [weak self] in
            guard let self else { return }
            // 잠든 사이 정각이 지나 깨어나자마자 불린 경우는 빛내지 않는다.
            if NotchGlowPolicy.isOnTime(target: target, now: Date()) {
                self.flashNotchGlow(.hourly)
            }
            self.refreshHourlyGlow()
        }
        timer.resume()
        hourlyGlowTimer = timer
    }

    private func startHourlyGlowObservers() {
        guard hourlyGlowObservers.isEmpty else { return }
        let reschedule: (Notification) -> Void = { [weak self] _ in self?.refreshHourlyGlow() }
        let center = NotificationCenter.default
        hourlyGlowWakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main,
            using: reschedule)
        hourlyGlowObservers = [
            center.addObserver(
                forName: .NSSystemClockDidChange, object: nil, queue: .main, using: reschedule),
            center.addObserver(
                forName: .NSSystemTimeZoneDidChange, object: nil, queue: .main, using: reschedule),
        ]
    }

    func stopHourlyGlowObservers() {
        hourlyGlowObservers.forEach { NotificationCenter.default.removeObserver($0) }
        hourlyGlowObservers = []
        if let hourlyGlowWakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(hourlyGlowWakeObserver)
            self.hourlyGlowWakeObserver = nil
        }
    }

    // MARK: Arrivals

    /// 새 스크린샷·다운로드를 지켜볼 폴더를 설정에 맞춘다. 그 선반이 노치에 놓여 있을 때만 지켜본다
    /// (놓이지 않은 선반의 폴더는 열지 않아, 그 때문에 macOS 폴더 접근 허락을 새로 묻지 않는다).
    /// Chap Drop은 빛나지 않는다: 파일을 끌어오는 동안 도커 테두리가 이미 빛나, 놓은 뒤 또 빛나면 겹친다.
    func refreshArrivalWatchers() {
        guard !isRunningTests else { return }
        let watches =
            config.notchGlowEnabled && config.notchGlowArrivals && config.notchLauncherEnabled
            && NotchLauncherController.notchScreen() != nil
        let placed = Set(config.notchWidgets)
        screenshotFolderWatcher = folderWatcher(
            screenshotFolderWatcher, enabled: watches && placed.contains(.screenshots),
            url: ScreenshotShelf.directory()
        ) { [weak self] in self?.checkScreenshotArrival() }
        downloadsFolderWatcher = folderWatcher(
            downloadsFolderWatcher, enabled: watches && placed.contains(.downloads),
            url: DownloadsShelf.directory()
        ) { [weak self] in self?.checkDownloadArrival() }
    }

    /// 지켜보는 폴더를 바꾸거나 멈춘다. 처음 지켜볼 때는 지금 가장 새 파일을 기억해 둬, 그 파일로 빛나지 않게 한다.
    private func folderWatcher(
        _ current: FolderChangeWatcher?, enabled: Bool, url: URL,
        onChange: @escaping () -> Void
    ) -> FolderChangeWatcher? {
        guard enabled else {
            current?.stop()
            return nil
        }
        if let current, current.url.standardizedFileURL == url.standardizedFileURL {
            return current
        }
        current?.stop()
        onChange()
        return FolderChangeWatcher(url: url, onChange: onChange)
    }

    private func checkScreenshotArrival() {
        let previous = ScreenshotShelf.lastKnownNewest
        ScreenshotShelf.recentScreenshotsAsync { [weak self] _ in
            guard
                NotchGlowPolicy.isNewArrival(
                    previous: previous, newest: ScreenshotShelf.lastKnownNewest, now: Date())
            else { return }
            self?.flashNotchGlow(.arrival)
        }
    }

    private func checkDownloadArrival() {
        let previous = DownloadsShelf.lastKnownNewest
        DownloadsShelf.newestDownloadAsync { [weak self] newest in
            guard NotchGlowPolicy.isNewArrival(previous: previous, newest: newest, now: Date())
            else { return }
            self?.flashNotchGlow(.arrival)
        }
    }
}

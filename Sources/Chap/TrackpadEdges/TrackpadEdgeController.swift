import AppKit
import CoreGraphics

/// Settings → Trackpad. 트랙패드 가장자리를 위아래로 밀어 음량·밝기를 바꾼다.
///
/// 스레드(FLOW I27): 트랙패드 콜백은 값만 복사해 `queue`로 넘긴다. 판정(`TrackpadEdgeRecognizer`)과
/// 음량·밝기 읽고 쓰기는 모두 `queue`에서 하고, 메인 스레드에는 HUD·진동·커서 고정만 넘긴다.
/// 권한은 묻지 않는다: 타이핑 직후 판정에는 마지막 키 입력 뒤 지난 시간만 쓰고 키는 읽지 않는다.
final class TrackpadEdgeController {
    private let queue = DispatchQueue(
        label: "com.mingyupark.Chap.trackpad-edges", qos: .userInteractive)
    private let source = MultitouchSource()
    private let volume = VolumeOutput()
    private let brightness = BrightnessOutput()
    // 메인 스레드에서만 쓴다.
    private lazy var hud = TrackpadEdgeHUD()
    private var wakeObserver: NSObjectProtocol?
    /// 음량·밝기 막대를 노치 양옆에 보여 준다(노치 활동). 보였으면 true. false면 노치 아래 떠 있는 막대를 쓴다.
    /// 메인 스레드에서 부른다.
    var notchPresenter: ((TrackpadEdgeAction, Double) -> Bool)?

    // `queue` 안에서만 읽고 쓴다.
    private var settings = TrackpadEdgeSettings.default
    private var recognizer = TrackpadEdgeRecognizer(thresholds: .init(touchGuard: .standard))
    private var level: TrackpadEdgeLevel?
    private var lastWritten: Double?

    /// 이 Mac에서 트랙패드 가장자리를 쓸 수 있는지(비공개 인터페이스를 불러올 수 있는지).
    static var isAvailable: Bool { MultitouchSource.isAvailable }
    /// 내장 화면 밝기를 바꿀 수 있는지. 없으면 Brightness를 고를 수 없다.
    static var isBrightnessAvailable: Bool { BrightnessOutput.isAvailable }

    /// 설정에 맞춰 트랙패드를 읽거나 멈춘다. 메인 스레드에서 부른다.
    func apply(_ newSettings: TrackpadEdgeSettings) {
        precondition(Thread.isMainThread)
        let edges = newSettings.activeEdges
        queue.async { [self] in
            settings = newSettings
            recognizer.thresholds = .init(
                touchGuard: newSettings.touchGuard, zone: newSettings.zone,
                requiresOption: newSettings.activation == .holdingOption)
            finish(recognizer.reset())
        }
        guard !edges.isEmpty, Self.isAvailable else {
            stop()
            return
        }
        let started = source.start { [weak self] frame in
            self?.queue.async { self?.handle(frame) }
        }
        guard started else { return }
        observeWake()
    }

    func stop() {
        precondition(Thread.isMainThread)
        source.stop()
        if let wakeObserver { NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver) }
        wakeObserver = nil
        queue.async { [self] in finish(recognizer.reset()) }
        Self.setCursorFrozen(false)
    }

    // MARK: - Frames (queue)

    private func handle(_ frame: TrackpadFrame) {
        let sinceKeyPress = CGEventSource.secondsSinceLastEventType(
            .combinedSessionState, eventType: .keyDown)
        // ⌥ 상태는 이벤트 소스 플래그로 읽는다(키를 읽지 않고, 권한이 필요 없다).
        let isOptionHeld = CGEventSource.flagsState(.combinedSessionState).contains(.maskAlternate)
        let events = recognizer.handle(
            frame, secondsSinceKeyPress: sinceKeyPress, edges: settings.activeEdges,
            isOptionHeld: isOptionHeld)
        for event in events { perform(event) }
    }

    private func perform(_ event: TrackpadEdgeEvent) {
        switch event {
        case .began(let edge):
            let action = settings.action(for: edge)
            guard let output = output(for: action), let start = output.read() else {
                // 읽을 수 없는 장치(음량을 바꿀 수 없는 출력 등)는 조용히 넘긴다.
                level = nil
                return
            }
            level = TrackpadEdgeLevel(startValue: start, speed: settings.speed)
            lastWritten = start
            let showsHUD = settings.showsHUD
            DispatchQueue.main.async { [weak self] in
                Self.setCursorFrozen(true)
                if showsHUD { self?.presentLevel(action, value: start) }
            }

        case .moved(let edge, let deltaY):
            guard var current = level else { return }
            let action = settings.action(for: edge)
            let crossedDetent = current.move(by: deltaY)
            level = current
            let value = current.value
            // 진동은 쓰기를 건너뛰는 프레임에서도 준다(눈금은 직전 프레임 기준으로 넘었다).
            let playsHaptic = settings.playsHaptics && crossedDetent
            let needsWrite = TrackpadEdgeLevel.needsWrite(value, lastWritten: lastWritten)
            if needsWrite {
                output(for: action)?.write(value)
                lastWritten = value
            }
            guard needsWrite || playsHaptic else { return }
            let showsHUD = settings.showsHUD && needsWrite
            DispatchQueue.main.async { [weak self] in
                if showsHUD { self?.presentLevel(action, value: value) }
                if playsHaptic {
                    NSHapticFeedbackManager.defaultPerformer.perform(
                        .alignment, performanceTime: .now)
                }
            }

        case .ended:
            level = nil
            lastWritten = nil
            DispatchQueue.main.async { [weak self] in
                Self.setCursorFrozen(false)
                self?.hud.scheduleHide()
            }
        }
    }

    private func finish(_ events: [TrackpadEdgeEvent]) {
        for event in events { perform(event) }
    }

    private func output(for action: TrackpadEdgeAction) -> SystemLevelOutput? {
        switch action {
        case .off: return nil
        case .volume: return volume
        case .brightness: return brightness
        }
    }

    // MARK: - Main thread

    /// 노치에 보일 수 있으면 노치에, 아니면(노치 없는 화면·도커가 열려 있을 때) 떠 있는 막대에.
    private func presentLevel(_ action: TrackpadEdgeAction, value: Double) {
        if notchPresenter?(action, value) == true {
            hud.hideNow()
        } else {
            hud.show(action, value: value)
        }
    }

    /// 조절하는 동안 커서를 멈춘다(공개 API, 권한 없음). 앱이 끝나면 시스템이 되돌린다.
    private static func setCursorFrozen(_ frozen: Bool) {
        CGAssociateMouseAndMouseCursorPosition(frozen ? 0 : 1)
    }

    /// 잠자기에서 깨어나면 트랙패드 장치가 새로 잡히므로 다시 연다.
    private func observeWake() {
        guard wakeObserver == nil else { return }
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            let current = self.queue.sync { self.settings }
            self.source.stop()
            self.apply(current)
        }
    }
}

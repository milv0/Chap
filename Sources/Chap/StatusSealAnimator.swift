import AppKit

/// 메뉴 막대 물범이 CPU·메모리 사용량에 따라 꼬리를 흔든다(RunCat처럼, 설정에서 켠 사람만).
/// 2초마다 CPU와 메모리를 재고(`SystemUsageSampler`, 권한 없음), 사용량 단계(`StatusSealPolicy`)에 맞는 박자로
/// 꼬리를 들고 내린다. 한가하면(CPU 10% 미만, 메모리 85% 미만) 쉬고 타이머도 꼬리 쪽은 멈춘다.
/// 화면이 꺼지거나 잠들면 멈추고 켜지면 다시 잰다. 동작 줄이기면 흔들지 않는다. 메인 스레드 전용.
final class StatusSealAnimator {
    /// 꼬리 자세가 바뀌었다. 상태 항목 그림을 바꾼다.
    var onPose: ((ChapMascot.Pose) -> Void)?
    private(set) var pose: ChapMascot.Pose = .rest
    private(set) var isRunning = false

    private var sampleTimer: Timer?
    private var frameTimer: Timer?
    private var frameDuration: Double?
    private var previousTicks: SystemUsagePolicy.CPUTicks?
    private var screenObservers: [NSObjectProtocol] = []
    private var screensAsleep = false

    /// 켜거나 끈다. 같은 상태면 아무 일도 하지 않는다.
    func setRunning(_ running: Bool) {
        guard running != isRunning else { return }
        isRunning = running
        if running {
            observeScreens()
            startSampling()
        } else {
            stopSampling()
            screenObservers.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
            screenObservers = []
        }
    }

    private func startSampling() {
        guard sampleTimer == nil, !screensAsleep else { return }
        previousTicks = SystemUsageSampler.cpuTicks()
        let timer = Timer(timeInterval: SystemUsagePolicy.interval, repeats: true) {
            [weak self] _ in
            self?.sample()
        }
        timer.tolerance = 0.5
        RunLoop.main.add(timer, forMode: .common)
        sampleTimer = timer
    }

    private func stopSampling() {
        sampleTimer?.invalidate()
        sampleTimer = nil
        previousTicks = nil
        setFrameDuration(nil)
    }

    private func sample() {
        guard let ticks = SystemUsageSampler.cpuTicks() else { return }
        defer { previousTicks = ticks }
        guard let previousTicks,
            let cpu = SystemUsagePolicy.cpuUsage(from: previousTicks, to: ticks)
        else { return }
        let memory = SystemUsageSampler.usedMemoryBytes().map {
            SystemUsagePolicy.memoryUsage(
                usedBytes: $0, totalBytes: SystemUsageSampler.totalMemoryBytes)
        }
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        setFrameDuration(
            reduceMotion ? nil : StatusSealPolicy.frameDuration(cpu: cpu, memory: memory))
    }

    /// 박자를 바꾼다. 같은 단계면 타이머를 그대로 두어 흔들기가 끊기지 않는다. nil이면 꼬리를 내리고 쉰다.
    private func setFrameDuration(_ duration: Double?) {
        guard duration != frameDuration else { return }
        frameDuration = duration
        frameTimer?.invalidate()
        frameTimer = nil
        guard let duration else {
            setPose(.rest)
            return
        }
        let timer = Timer(timeInterval: duration, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.setPose(self.pose == .rest ? .tailUp : .rest)
        }
        timer.tolerance = duration * 0.1
        RunLoop.main.add(timer, forMode: .common)
        frameTimer = timer
    }

    private func setPose(_ next: ChapMascot.Pose) {
        guard next != pose else { return }
        pose = next
        onPose?(next)
    }

    private func observeScreens() {
        let center = NSWorkspace.shared.notificationCenter
        screenObservers = [
            center.addObserver(
                forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main
            ) { [weak self] _ in
                self?.screensAsleep = true
                self?.stopSampling()
            },
            center.addObserver(
                forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main
            ) { [weak self] _ in
                guard let self else { return }
                self.screensAsleep = false
                if self.isRunning { self.startSampling() }
            },
        ]
    }
}

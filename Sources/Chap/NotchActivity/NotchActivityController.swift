import AppKit
import SwiftUI

/// 노치 양옆으로 잠깐 펼쳐지는 알림(음량·밝기, 전원, 새 스크린샷, 다운로드 완료)을 한 번에 하나씩 보여 준다.
///
/// - 노치가 있는 화면에서만, 도커가 접혀 있고 가림막이 없을 때만 보인다. 노치가 없는 화면에는 창을 띄우지 않는다(I16).
/// - 도커가 열리면 바로 치운다(도커가 같은 자리를 쓴다).
/// - 음량·밝기·전원은 클릭을 받지 않는다. 스크린샷·다운로드는 누르면 그 파일을 Finder에서 보여 준다.
/// - 메인 스레드에서만 부른다. 순서 규칙은 `NotchActivityQueue`(ChapCore)에 있다.
final class NotchActivityController {
    /// 지금 보여도 되는지(도커가 접혀 있고 가림막이 없는지). AppDelegate가 채운다.
    var canShowProvider: () -> Bool = { true }

    private var queue = NotchActivityQueue()
    private let model = NotchActivityModel()
    private var window: NSWindow?
    private var advanceTimer: Timer?
    private var collapseWork: DispatchWorkItem?

    /// Drop·Timer 배지보다 한 단계 위. 펼쳐진 동안 배지를 덮는다.
    private static let level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 2)
    /// 접히는 애니메이션이 끝난 뒤 창을 내리는 시간.
    private static let collapseDuration: TimeInterval = 0.35
    /// 마우스가 나간 뒤 남아 있는 시간.
    private static let lingerAfterHover: TimeInterval = 1.5

    /// 알림을 보여 준다.
    /// - Returns: 노치에 보였으면 true. 노치가 없거나 도커가 열려 있으면 false(호출자가 다른 방법을 쓴다).
    @discardableResult
    func show(_ activity: NotchActivity) -> Bool {
        precondition(Thread.isMainThread)
        guard let screen = NotchLauncherController.notchScreen(), canShowProvider() else {
            return false
        }
        let now = Date()
        if queue.push(activity, now: now) || window == nil || !model.isExpanded {
            present(on: screen)
        }
        scheduleAdvance()
        return true
    }

    /// 모두 치운다(도커가 열릴 때, 화면 구성이 바뀔 때).
    func dismissAll() {
        precondition(Thread.isMainThread)
        queue.clear()
        advanceTimer?.invalidate()
        advanceTimer = nil
        collapse(animated: false)
    }

    // MARK: - Private

    private func present(on screen: NSScreen) {
        collapseWork?.cancel()
        collapseWork = nil
        let notch = NotchLauncherController.notchRect(on: screen)
        let hasActions = queue.current.map(NotchActivityView.hasActions) ?? false
        let size = NotchActivityView.size(
            notchWidth: notch.width, notchHeight: notch.height, hasActions: hasActions)
        let frame = NSRect(
            x: notch.midX - size.width / 2, y: notch.maxY - size.height,
            width: size.width, height: size.height)
        let window = window ?? makeWindow(notchWidth: notch.width, notchHeight: notch.height)
        window.setFrame(frame, display: false)
        // 음량·밝기·전원은 클릭을 메뉴 막대에 넘긴다. 파일 알림만 누를 수 있다.
        window.ignoresMouseEvents = !hasActions
        model.isHovered = false
        model.activity = queue.current
        window.orderFrontRegardless()
        self.window = window
        if !model.isExpanded {
            // 접힌(노치 폭) 모양으로 한 번 그린 뒤 펼쳐야 애니메이션이 노치에서 시작한다.
            DispatchQueue.main.async { [weak self] in self?.model.isExpanded = true }
        }
    }

    private func makeWindow(notchWidth: CGFloat, notchHeight: CGFloat) -> NSWindow {
        let window = NotchAuxiliaryWindow.make(frame: .zero, level: Self.level)
        model.onHoverChange = { [weak self] hovering in self?.hoverChanged(hovering) }
        model.onOpen = { [weak self] url in
            NSWorkspace.shared.open(url)
            self?.finishNow()
        }
        model.onReveal = { [weak self] url in
            NSWorkspace.shared.activateFileViewerSelecting([url])
            self?.finishNow()
        }
        let hosting = NSHostingView(
            rootView: NotchActivityView(
                model: model, notchWidth: notchWidth, notchHeight: notchHeight))
        window.contentView = hosting
        return window
    }

    private func scheduleAdvance() {
        advanceTimer?.invalidate()
        guard let ends = queue.currentEnds else { return }
        let timer = Timer(fire: ends, interval: 0, repeats: false) { [weak self] _ in
            self?.advance()
        }
        RunLoop.main.add(timer, forMode: .common)
        advanceTimer = timer
    }

    private func advance() {
        guard queue.advance(now: Date()) else { return }
        guard queue.current != nil, let screen = NotchLauncherController.notchScreen(),
            canShowProvider()
        else {
            queue.clear()
            collapse(animated: true)
            return
        }
        present(on: screen)
        scheduleAdvance()
    }

    private func collapse(animated: Bool) {
        guard let window else { return }
        model.isExpanded = false
        collapseWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            window.orderOut(nil)
            self?.model.activity = nil
        }
        collapseWork = work
        DispatchQueue.main.asyncAfter(
            deadline: .now() + (animated ? Self.collapseDuration : 0), execute: work)
    }

    /// 마우스가 올라가 있는 동안은 사라지지 않는다. 나가면 잠깐 뒤(1.5초) 이어서 사라진다.
    private func hoverChanged(_ hovering: Bool) {
        if hovering {
            advanceTimer?.invalidate()
            advanceTimer = nil
        } else {
            queue.extendCurrent(until: Date().addingTimeInterval(Self.lingerAfterHover))
            scheduleAdvance()
        }
    }

    /// 단추를 누른 뒤: 바로 접는다.
    private func finishNow() {
        queue.clear()
        advanceTimer?.invalidate()
        advanceTimer = nil
        collapse(animated: true)
    }
}

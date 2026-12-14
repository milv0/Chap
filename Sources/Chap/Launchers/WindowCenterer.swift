import AppKit
import ApplicationServices

/// Center Window: 맨 앞 앱의 포커스 창을 지금 크기 그대로 화면 가운데로 옮긴다(⌥/).
///
/// 런처 창 재사용(FLOW I14)과 달리 이 기능은 **사용자가 지금 보고 있는 창**을 옮기는 것이 목적이라
/// 포커스 창을 쓴다. 손쉬운 사용 권한 말고는 아무것도 묻지 않고, 창 내용은 읽지 않는다.
/// AX 호출은 응답 없는 앱이 메인 스레드를 막지 않도록 전용 직렬 큐에서 한다.
enum WindowCenterer {
    private static let queue = DispatchQueue(
        label: "com.mingyupark.Chap.center-window", qos: .userInitiated)

    /// - Parameter onPlaced: 창이 요청한 자리에 맞춰졌을 때 메인 스레드에서 부른다(노치 빛 등).
    static func centerFrontWindow(on screen: NSScreen, onPlaced: @escaping () -> Void) {
        precondition(Thread.isMainThread)
        guard let app = NSWorkspace.shared.frontmostApplication else { return }
        let pid = app.processIdentifier
        let isOffice = AppLauncher.isMicrosoftOfficeApp(bundleId: app.bundleIdentifier)
        // 화면 값은 메인 스레드에서 읽어 큐로 넘긴다.
        let visibleFrame = screen.visibleFrame
        let primaryHeight = NSScreen.screens.first?.frame.height ?? screen.frame.height

        queue.async {
            guard let window = focusedWindow(pid: pid),
                isMovable(window, isMicrosoftOffice: isOffice),
                let size = LauncherUtils.axGetSize(window)
            else {
                Log.launcher.info("Center Window: no movable front window")
                return
            }
            let canResize = AXIntrospection.isAttributeSettable(
                window, kAXSizeAttribute as CFString)
            let frame = CenterWindowPolicy.centeredFrame(
                windowSize: size, visibleFrame: visibleFrame, primaryHeight: primaryHeight,
                canResize: canResize)
            let isPlaced =
                canResize
                ? applyBounds(window, frame: frame) : moveOnly(window, to: frame.origin)
            guard isPlaced else { return }
            DispatchQueue.main.async(execute: onPlaced)
        }
    }

    /// 크기를 바꿀 수 있는 창: 크기·자리를 함께 맞추고 읽어 확인한다.
    private static func applyBounds(_ window: AXUIElement, frame: CGRect) -> Bool {
        let result = LauncherUtils.axApplyBounds(
            window, position: frame.origin, size: frame.size)
        Log.launcher.info(
            "Center Window: level=\(result.level.rawValue, privacy: .public) pos=\(result.positionWithinTolerance) size=\(result.sizeWithinTolerance)"
        )
        return result.level == .fullyApplied
    }

    /// 크기를 바꿀 수 없는 창(계산기 등): 자리만 옮기고 읽어 확인한다.
    private static func moveOnly(_ window: AXUIElement, to origin: CGPoint) -> Bool {
        let error = LauncherUtils.axSetPosition(window, origin)
        usleep(20_000)
        let isPlaced =
            LauncherUtils.axGetPosition(window).map {
                abs($0.x - origin.x) <= AXBoundsResult.defaultTolerance
                    && abs($0.y - origin.y) <= AXBoundsResult.defaultTolerance
            } ?? false
        Log.launcher.info(
            "Center Window: move-only error=\(error.rawValue, privacy: .public) pos=\(isPlaced)")
        return isPlaced
    }

    /// 앱의 포커스 창. 없으면 메인 창.
    private static func focusedWindow(pid: pid_t) -> AXUIElement? {
        let app = LauncherUtils.axApplication(pid: pid)
        for attribute in [kAXFocusedWindowAttribute, kAXMainWindowAttribute] {
            var value: AnyObject?
            if AXUIElementCopyAttributeValue(app, attribute as CFString, &value) == .success,
                let value, let window = AXIntrospection.element(from: value)
            {
                // 창 요소는 앱 요소의 제한 시간을 물려받지 않는다. 응답 없는 앱이 큐를 오래 막지 않게 한다.
                AXUIElementSetMessagingTimeout(window, AXResizePolicy.messagingTimeoutSeconds)
                return window
            }
        }
        return nil
    }

    /// 옮겨도 되는 창인지: 보통 창(또는 Office 창)이고, 위치를 바꿀 수 있고,
    /// 전체 화면이나 Dock으로 내린 창이 아니다. 크기는 바꿀 수 없어도 된다(그때는 자리만 옮긴다).
    private static func isMovable(_ window: AXUIElement, isMicrosoftOffice: Bool) -> Bool {
        var role: AnyObject?
        var subrole: AnyObject?
        _ = AXUIElementCopyAttributeValue(window, kAXRoleAttribute as CFString, &role)
        _ = AXUIElementCopyAttributeValue(window, kAXSubroleAttribute as CFString, &subrole)
        guard
            AppLauncher.isEligibleWindowMetadata(
                role: role as? String, subrole: subrole as? String,
                canSetPosition: AXIntrospection.isAttributeSettable(
                    window, kAXPositionAttribute as CFString),
                // 런처 리사이즈와 달리 Center Window는 크기를 못 바꾸는 창도 옮긴다.
                canSetSize: true,
                isMicrosoftOffice: isMicrosoftOffice)
        else { return false }
        return !boolAttribute(window, "AXFullScreen")
            && !boolAttribute(window, kAXMinimizedAttribute as String)
    }

    private static func boolAttribute(_ element: AXUIElement, _ name: String) -> Bool {
        var value: AnyObject?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success
        else { return false }
        return (value as? Bool) ?? false
    }
}

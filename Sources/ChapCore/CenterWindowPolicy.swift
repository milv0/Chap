import CoreGraphics
import Foundation

/// Center Window: ⌥ 단축키 하나로 맨 앞 창을 지금 크기 그대로, 마우스가 있는 화면 가운데로 옮긴다.
/// 기본 키는 ⌥/ (Chap의 ⌥. ⌥, 바로 옆). 사이트 단축키, Quick Note, Cover Screens가 먼저다.
public enum CenterWindowPolicy {
    /// 처음 쓰는 키.
    public static let defaultKey = "/"

    /// 이 키를 Center Window가 쓸 수 없는 이유. nil이면 쓸 수 있다.
    public static func conflict(
        for key: String?, sites: [Site], quickNoteKey: String?, coverScreensKey: String?
    ) -> QuickNoteShortcutPolicy.Conflict? {
        var taken: [(key: String, name: String)] = []
        if let quickNoteKey { taken.append((key: quickNoteKey, name: "Quick Note")) }
        if let coverScreensKey { taken.append((key: coverScreensKey, name: "Cover Screens")) }
        return QuickNoteShortcutPolicy.conflict(for: key, sites: sites, taken: taken)
    }

    /// 실제로 등록할 키. 키가 있고 예약키·사이트·Quick Note·Cover Screens와 겹치지 않을 때만.
    public static func registeredKey(
        _ shortcut: String?, sites: [Site], quickNoteKey: String?, coverScreensKey: String?
    ) -> String? {
        guard let key = QuickNoteShortcutPolicy.normalized(shortcut),
            conflict(
                for: key, sites: sites, quickNoteKey: quickNoteKey,
                coverScreensKey: coverScreensKey) == nil
        else { return nil }
        return key
    }

    /// 창을 옮길 자리(AX 좌표: 주 화면 왼쪽 위 원점, y는 아래로). 크기는 그대로 두되 화면의 보이는 영역
    /// (메뉴 막대·Dock 제외)보다 크면 그만큼 줄인다. 정수 pt로 맞춘다.
    public static func centeredFrame(
        windowSize: CGSize, visibleFrame: CGRect, primaryHeight: CGFloat
    ) -> CGRect {
        let width = Int(min(windowSize.width, visibleFrame.width).rounded(.down))
        let height = Int(min(windowSize.height, visibleFrame.height).rounded(.down))
        let bounds = centeredBounds(
            fittedWidth: width, fittedHeight: height, visibleFrame: visibleFrame,
            primaryHeight: primaryHeight)
        return CGRect(x: bounds.left, y: bounds.top, width: width, height: height)
    }
}

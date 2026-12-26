import Foundation

/// 설정 Slots 판에서 위젯을 놓고 옮기는 규칙. 선반 2칸은 고정이고, 나머지 4칸에 위젯을 놓는다.
public enum NotchSlotsBoard {
    /// 칸에 끌어 놓을 수 있는 위젯(선반은 고정 칸에서 켜고 끄기만 한다).
    public static let paletteWidgets: [NotchWidget] = [
        .launchers, .apps, .awake, .todo, .textTools,
    ]

    /// `widget`을 `index` 칸에 놓는다. 같은 위젯이 다른 칸에 있으면 자리를 맞바꾸고, 원래 칸의 위젯은
    /// 비운 칸으로 간다. 놓을 수 없는 칸이면 nil.
    public static func assigning(
        _ widget: NotchWidget, to index: Int, in widgets: [NotchWidget]
    ) -> [NotchWidget]? {
        guard widgets.indices.contains(index), widget.fits(slot: index) else { return nil }
        var next = widgets
        if widget != .none, let existing = next.firstIndex(of: widget), existing != index {
            next[existing] = next[index]
        }
        next[index] = widget
        return next
    }

    /// 칸에 없는 위젯(Add 줄).
    public static func unplaced(in widgets: [NotchWidget]) -> [NotchWidget] {
        paletteWidgets.filter { !widgets.contains($0) }
    }
}

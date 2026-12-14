import CoreGraphics

/// 노치 런처의 표시 조건과 패널 위치를 결정하는 순수 정책.
///
/// AppKit 화면 조회와 분리해 두어 노치 없는 Mac(Air M1, 외장 모니터, Mac mini)
/// 동작을 테스트로 고정할 수 있다.
public enum NotchLauncherPolicy {
    /// 노치 장비 판별. macOS는 노치 높이를 화면 상단 safe area inset으로 보고한다.
    public static func hasNotch(topSafeAreaInset: CGFloat) -> Bool {
        topSafeAreaInset > 0
    }

    /// 사용자가 켜면 표시한다. 노치가 없는 Mac에서는 가짜 노치를 그리지 않고,
    /// 화면 위쪽 가운데의 보이지 않는 구역(`hoverZone`)에 마우스를 올리면 같은 도커가 펼쳐진다.
    public static func shouldPresent(enabled: Bool) -> Bool { enabled }

    /// 노치가 없는 화면에서 쓰는 가짜 노치 폭. 하드웨어 노치 폭을 못 읽을 때의 폴백과 같은 값이라
    /// 도커 실루엣이 같다.
    public static let syntheticNotchWidth: CGFloat = 200

    /// 검정 띠(상단바 구간) 높이. 노치가 있으면 노치 높이, 없으면 메뉴 막대 높이를 쓴다.
    /// 노치 없는 화면에서도 띠가 메뉴 막대를 정확히 덮어 도커가 화면 위에서 자라난 것처럼 보인다.
    public static func stripInset(topSafeAreaInset: CGFloat, menuBarHeight: CGFloat) -> CGFloat {
        hasNotch(topSafeAreaInset: topSafeAreaInset) ? topSafeAreaInset : max(menuBarHeight, 24)
    }

    /// 노치가 없을 때 마우스를 올리면 도커가 열리는 구역. 가짜 노치 자리에 해당하며
    /// 창을 띄우지 않으므로 메뉴 막대를 가리거나 클릭을 가로채지 않는다.
    public static func hoverZone(screenFrame: CGRect, stripInset: CGFloat) -> CGRect {
        CGRect(
            x: screenFrame.midX - syntheticNotchWidth / 2,
            y: screenFrame.maxY - stripInset,
            width: syntheticNotchWidth,
            height: stripInset)
    }

    /// 일반 hover는 표시할 슬롯이 있어야 하지만, 파일 드래그는 슬롯이 없어도
    /// Drop here 피드백을 위해 빈 패널을 만들어야 한다.
    public static func shouldBuildPanel(hasSlots: Bool, forDrop: Bool) -> Bool {
        hasSlots || forDrop
    }

    /// 화면 최상단에 붙여 노치를 검정으로 감싼다. 반환 높이는 상단바 구간
    /// (`topSafeAreaInset`)과 콘텐츠 높이의 합이며, 좌표는 AppKit 기준
    /// (원점 좌하단)으로 `screenFrame`의 원점을 보존한다.
    public static func panelFrame(
        screenFrame: CGRect, topSafeAreaInset: CGFloat, contentSize: CGSize
    ) -> CGRect {
        let height = topSafeAreaInset + contentSize.height
        return CGRect(
            x: screenFrame.midX - contentSize.width / 2,
            y: screenFrame.maxY - height,
            width: contentSize.width,
            height: height)
    }

    /// 노치 오른쪽에 붙는 Drop 배지 도커의 프레임. 보이는 본체는
    /// `NotchGeometry.badgeBodyWidth` × 노치 높이이고, 왼쪽 겹침(overlap)은
    /// 노치 밑으로, 오른쪽 플레어는 본체 바깥으로 나가 상단바에 합류한다.
    /// 폭 = 겹침 + 본체 폭 + 플레어.
    public static let dropBadgeNotchOverlap: CGFloat = NotchGeometry.badgeNotchOverlap

    public static func dropBadgeFrame(notchRect: CGRect) -> CGRect {
        CGRect(
            x: notchRect.maxX - dropBadgeNotchOverlap,
            y: notchRect.minY,
            width: dropBadgeNotchOverlap + NotchGeometry.badgeBodyWidth
                + NotchGeometry.badgeFlareRadius,
            height: notchRect.height)
    }

    /// 노치 왼쪽에 붙는 타이머 배지의 프레임. Drop 배지를 좌우로 뒤집은 자리다:
    /// 오른쪽 겹침은 노치 밑으로, 왼쪽 플레어는 본체 바깥으로 나가 메뉴 막대에 합류한다.
    public static func timerBadgeFrame(notchRect: CGRect) -> CGRect {
        let width =
            dropBadgeNotchOverlap + NotchGeometry.timerBadgeBodyWidth
            + NotchGeometry.badgeFlareRadius
        return CGRect(
            x: notchRect.minX + dropBadgeNotchOverlap - width, y: notchRect.minY,
            width: width, height: notchRect.height)
    }

    /// 펼친 도커의 최소 폭. 위젯이 적어도 노치 양옆 상태 영역(Keep Awake 시계, Drop·Mirror·
    /// Quick Note 아이콘)을 넉넉히 감싸고, 칸이 두세 개뿐일 때 도커가 노치에 붙어 보이지 않게 한다.
    /// 칸이 적을 때(0~3칸) 검정 띠의 곡선이 줄어들 수 있는 가장 짧은 길이. 이보다 짧으면 띠 끝이 꺾여 보인다.
    public static let minimumStripFalloff: CGFloat = 40

    /// 노치 폭 기준 최소 도커 폭: 노치 + 양쪽 상태 영역(110pt씩) + 양쪽 최소 곡선 + 위 모서리 플레어.
    /// 검정 띠(노치·물범·띠 아이콘)는 늘 감싸고, 그보다 넓은 것은 칸 내용이 정한다. 칸을 비우거나
    /// 두세 칸만 쓰면 도커가 그만큼 좁아진다(14" 노치 185pt면 505pt).
    public static func dockMinWidth(notchWidth: CGFloat) -> CGFloat {
        notchWidth + 2 * NotchGeometry.stripPlateauSideWidth
            + 2 * (minimumStripFalloff + NotchGeometry.dockFlareRadius)
    }

    /// 검정 띠 곡선 길이: 넓은 도커는 `stripFalloff`(90pt), 좁은 도커는 남는 폭만큼(최소 `minimumStripFalloff`).
    public static func stripFalloff(dockWidth: CGFloat, plateauHalfWidth: CGFloat) -> CGFloat {
        let room = dockWidth / 2 - plateauHalfWidth - NotchGeometry.dockFlareRadius
        return min(NotchGeometry.stripFalloff, max(minimumStripFalloff, room))
    }

    /// 띠 팝업(Mirror 미리보기)이 열렸을 때 도커가 가져야 할 최소 높이(띠 포함). 칸이 없어 도커가 낮아도
    /// 미리보기와 그림자가 창 밖으로 잘리지 않게 한다.
    public static func stripPopupMinimumHeight(stripHeight: CGFloat, popupHeight: CGFloat)
        -> CGFloat
    {
        stripPopupCenter(
            iconCenterX: 0, popupSize: CGSize(width: 0, height: popupHeight),
            containerWidth: 0, stripHeight: stripHeight
        ).y + popupHeight / 2 + 14
    }

    /// 도커 창 크기를 바꿀 때 커지는 쪽은 바로, 작아지는 쪽은 내용 애니메이션이 끝난 뒤에 맞춘다.
    /// 그래야 칸이 빠지는 동안 아직 넓은 내용이 창 밖으로 잘리지 않는다.
    /// - Returns: `immediate`는 지금 맞출 크기(현재와 목표의 각 변 최댓값), `deferred`는
    ///   `shrinkDelay` 뒤 맞출 최종 크기. 바꿀 것이 없으면 nil.
    public static func resizeSteps(current: CGSize, target: CGSize) -> (
        immediate: CGSize?, deferred: CGSize?
    ) {
        let grown = CGSize(
            width: max(current.width, target.width), height: max(current.height, target.height))
        return (grown == current ? nil : grown, grown == target ? nil : target)
    }

    /// 칸을 펼치기 직전에 창을 미리 넓힐 크기. 펼친 내용이 창보다 넓은 순간이 생기면 도커 양 끝이
    /// 창 경계에 잘려 노치가 접혔다 펼쳐지는 것처럼 보이므로, 칸 폭 + 칸 간격만큼 먼저 넓힌다.
    /// 실제보다 넓으면(최소 폭 안에서 펼친 경우) 레이아웃 뒤 `resizeSteps`가 애니메이션 후에 맞춰 줄인다.
    public static func preExpandSize(current: CGSize, slotWidth: CGFloat, gap: CGFloat) -> CGSize {
        CGSize(width: current.width + slotWidth + gap, height: current.height)
    }

    /// 작아지는 창 크기를 맞추기까지의 지연. 칸 접기 애니메이션(0.22초)보다 조금 길다.
    public static let shrinkDelay: Double = 0.26

    /// 상단 띠 왼쪽(노치 왼쪽)에 무엇을 둘지.
    public enum StripLeading: Equatable, Sendable {
        /// Chap 마스코트(물범).
        case mascot
    }

    /// 띠 왼쪽에는 늘 물범이 있다. Keep Awake 칸은 다이얼과 남은 시간을 맡고, 물범은 띠에서 Keep Awake 상태를
    /// 보여 준다(켜짐: 깨어 꼬리를 흔듦, 30분 미만: 졸림). 그래서 Keep Awake 칸이 보여도 띠 좌우가 비지 않는다.
    public static func stripLeading() -> StripLeading {
        .mascot
    }

    /// 접힌 선반 아이콘 중심의 노치 왼쪽 끝 기준 거리(왼쪽으로). 오른쪽 띠 도구
    /// (`dropBadgeIconCenterOffset`부터 `stripToolPitch` 간격)와 노치를 기준으로 대칭이다.
    public static func leftStripIconCenterOffsets(count: Int) -> [CGFloat] {
        (0..<max(count, 0)).map { dropBadgeIconCenterOffset + CGFloat($0) * stripToolPitch }
    }

    /// 띠 물범 중심의 노치 왼쪽 끝 기준 거리. 접힌 아이콘이 없으면 왼쪽 상태 영역 가운데,
    /// 있으면 아이콘 바깥쪽(상태 영역 바깥 끝에서 6pt 안쪽)으로 비켜선다.
    public static func stripMascotCenterOffset(collapsedIconCount: Int) -> CGFloat {
        let side = NotchGeometry.stripPlateauSideWidth
        guard collapsedIconCount > 0 else { return side / 2 }
        let halfMascot = CGFloat(ChapMascot.width) * ChapMascot.stripPixelSize / 2
        return side - halfMascot - 6
    }

    /// 상단 띠 도구 아이콘(Mirror, Quick Note)의 누름 폭과 간격.
    public static let stripToolPitch: CGFloat = 28

    /// Drop 배지 아이콘 중심의 노치 오른쪽 끝 기준 거리. 배지 본체(34pt)는 노치 밑으로
    /// 18pt 파고든 뒤 시작하고, 아이콘은 본체 가운데에서 왼쪽으로 4pt 광학 보정된다.
    public static let dropBadgeIconCenterOffset: CGFloat = NotchGeometry.badgeBodyWidth / 2 - 4

    /// 상단 띠 도구 아이콘들의 중심 위치(노치 오른쪽 끝 기준). Drop 배지가 있으면 배지 바로
    /// 오른쪽부터, 없으면 배지 자리부터 `stripToolPitch` 간격으로 나란히 둔다.
    public static func stripToolCenterOffsets(besideDropBadge: Bool, count: Int) -> [CGFloat] {
        let first = dropBadgeIconCenterOffset + (besideDropBadge ? stripToolPitch : 0)
        return (0..<max(count, 0)).map { first + CGFloat($0) * stripToolPitch }
    }

    /// 띠 도구 팝업(Mirror 미리보기, Quick Note 카드)의 중심. 아이콘 아래 8pt에 걸고,
    /// 도커 가장자리에서 12pt 안쪽으로 가로 위치를 제한한다.
    public static func stripPopupCenter(
        iconCenterX: CGFloat, popupSize: CGSize, containerWidth: CGFloat, stripHeight: CGFloat
    ) -> CGPoint {
        let halfWidth = popupSize.width / 2
        let x = min(max(iconCenterX, halfWidth + 12), containerWidth - halfWidth - 12)
        return CGPoint(x: x, y: stripHeight + 8 + popupSize.height / 2)
    }

    /// 도커 안 클릭이 열린 띠 팝업을 접어야 하는지. 팝업 안 클릭은 유지하고, 상단 띠 클릭은
    /// 각 아이콘 버튼이 직접 처리하므로 건드리지 않는다 (아이콘으로 다시 열리는 것을 막는다).
    public static func shouldCollapseStripPopup(
        click: CGPoint, popupFrame: CGRect, stripHeight: CGFloat
    ) -> Bool {
        click.y > stripHeight && !popupFrame.contains(click)
    }

    /// Drop 배지는 보관함에 파일이 있을 때만 보인다.
    public static func shouldShowDropBadge(fileCount: Int) -> Bool {
        fileCount > 0
    }
}

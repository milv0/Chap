import SwiftUI

/// 노치가 접혀 있을 때 노치 왼쪽에 붙는 상태 배지. Drop 배지(오른쪽)를 좌우로 뒤집은 모양이다:
/// 노치 쪽(오른쪽)은 직선으로 하드웨어와 이어지고, 바깥(왼쪽)은 오목 플레어로 메뉴 막대에 합류한다.
/// 타이머가 돌면 남은 시계(`12:34`), 타이머 없이 Keep Awake만 켜져 있으면 번개와 짧은 남은 시간(`3h`).
struct NotchTimerBadgeView: View {
    enum Kind {
        case timer
        case keepAwake
    }

    let endDate: Date
    var kind: Kind = .timer

    var body: some View {
        ZStack {
            NotchBadgeShape(
                flareRadius: NotchGeometry.badgeFlareRadius,
                bottomCornerRadius: NotchGeometry.badgeCornerRadius
            )
            .fill(Color.black)
            .scaleEffect(x: -1, y: 1)

            // 타이머는 초 단위로, Keep Awake는 분 단위로만 바뀌므로 30초마다 다시 그린다.
            TimelineView(.periodic(from: .now, by: kind == .timer ? 1 : 30)) { context in
                label(now: context.date)
            }
            .padding(.leading, NotchGeometry.badgeFlareRadius)
            .padding(.trailing, NotchLauncherPolicy.dropBadgeNotchOverlap)
        }
    }

    @ViewBuilder
    private func label(now: Date) -> some View {
        switch kind {
        case .timer:
            let remaining = endDate.timeIntervalSince(now)
            Text(TimerPolicy.clockLabel(until: endDate, now: now))
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .monospacedDigit()
                // 마지막 1분은 액센트로 바꿔 곧 끝난다는 것만 조용히 알린다.
                .foregroundColor(remaining <= 60 ? DS.accentLight : DS.notchStripIconColor())
                .lineLimit(1)
                .fixedSize()
                .accessibilityLabel(
                    "Timer, \(TimerPolicy.clockLabel(until: endDate, now: now)) left")
        case .keepAwake:
            HStack(spacing: 2) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(DS.accentLight)
                Text(KeepAwakePolicy.badgeLabel(until: endDate, now: now))
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(DS.notchStripIconColor())
            }
            .lineLimit(1)
            .fixedSize()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                "Keep Awake, \(KeepAwakePolicy.remainingLabel(until: endDate, now: now)) left")
        }
    }
}

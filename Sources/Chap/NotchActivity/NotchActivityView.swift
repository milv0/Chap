import SwiftUI

/// 노치 활동 창이 그리는 상태. 컨트롤러(메인 스레드)가 바꾼다.
final class NotchActivityModel: ObservableObject {
    @Published var activity: NotchActivity?
    /// 펼쳐져 있는지. false로 바뀌면 노치 폭으로 접히며 사라진다.
    @Published var isExpanded = false
}

/// 노치 양옆으로 펼쳐지는 검정 섬. 가운데는 하드웨어 노치와 이어지고, 양끝 위 모서리는 Drop·Timer 배지와
/// 같은 오목 플레어로 메뉴 막대에 합류한다. 왼쪽 날개에는 아이콘과 이름, 오른쪽 날개에는 값이 놓인다.
/// 모든 알림은 노치 높이 그대로 양옆으로만 펼친다.
struct NotchActivityView: View {
    @ObservedObject var model: NotchActivityModel
    let notchWidth: CGFloat
    let notchHeight: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// 날개 하나의 폭(노치 바깥). 검정 띠 양옆 상태 영역과 같은 폭이다.
    static let wingWidth = NotchGeometry.stripPlateauSideWidth
    /// 창 크기: 노치 높이 그대로, 양옆으로만 펼친다(노치 아래로 내려오지 않는다).
    static func size(notchWidth: CGFloat, notchHeight: CGFloat) -> CGSize {
        CGSize(
            width: notchWidth + 2 * (wingWidth + NotchGeometry.badgeFlareRadius),
            height: notchHeight)
    }

    private var fullWidth: CGFloat {
        notchWidth + 2 * (Self.wingWidth + NotchGeometry.badgeFlareRadius)
    }

    var body: some View {
        let width = model.isExpanded ? fullWidth : notchWidth
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                island
                    .frame(width: width, height: notchHeight)
                content
                    .frame(width: fullWidth, height: notchHeight, alignment: .top)
                    .opacity(model.isExpanded ? 1 : 0)
                    .frame(width: width, height: notchHeight)
                    .clipped()
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .animation(
            reduceMotion
                ? .easeOut(duration: 0.15) : .spring(response: 0.38, dampingFraction: 0.82),
            value: model.isExpanded
        )
    }

    /// 가운데(노치 쪽)가 직선인 배지 두 쪽을 좌우로 붙인 모양.
    private var island: some View {
        HStack(spacing: 0) {
            NotchBadgeShape(
                flareRadius: NotchGeometry.badgeFlareRadius,
                bottomCornerRadius: NotchGeometry.badgeCornerRadius
            )
            .fill(Color.black)
            .scaleEffect(x: -1, y: 1)
            NotchBadgeShape(
                flareRadius: NotchGeometry.badgeFlareRadius,
                bottomCornerRadius: NotchGeometry.badgeCornerRadius
            )
            .fill(Color.black)
        }
    }

    @ViewBuilder
    private var content: some View {
        if let activity = model.activity {
            HStack(spacing: 0) {
                // 날개 하나 = 플레어 + 상태 영역. 여백은 그 안에 둬 전체가 섬 폭과 정확히 같다.
                leftWing(activity)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.leading, NotchGeometry.badgeFlareRadius + 12)
                    .padding(.trailing, 6)
                    .frame(
                        width: Self.wingWidth + NotchGeometry.badgeFlareRadius,
                        alignment: .leading)
                Color.clear.frame(width: notchWidth)
                rightWing(activity)
                    .padding(.trailing, NotchGeometry.badgeFlareRadius + 12)
                    .padding(.leading, 6)
                    .frame(
                        width: Self.wingWidth + NotchGeometry.badgeFlareRadius,
                        alignment: .trailing)
            }
            .frame(height: notchHeight)
            .foregroundColor(.white)
            .accessibilityElement(children: .combine)
            .id(activity.kind)
            .transition(.opacity)
        }
    }

    @ViewBuilder
    private func leftWing(_ activity: NotchActivity) -> some View {
        switch activity {
        case .level(let action, let value):
            Image(systemName: Self.levelSymbol(action, value: value))
                .font(.system(size: 13, weight: .semibold))
                .accessibilityLabel(action.title)
        case .power(let state):
            Label {
                Text(
                    state.isPluggedIn
                        ? (state.isCharging ? "Charging" : "Plugged In") : "On Battery")
            } icon: {
                Image(systemName: state.symbolName)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundColor(state.isPluggedIn ? .green : .white)
            }
            .labelStyle(.titleAndIcon)
            .font(.system(size: 12, weight: .semibold))
        case .screenshot:
            Label("Screenshot", systemImage: "camera.viewfinder")
                .font(.system(size: 12, weight: .semibold))
        case .download:
            Label("Downloaded", systemImage: "arrow.down.circle.fill")
                .font(.system(size: 12, weight: .semibold))
        }
    }

    @ViewBuilder
    private func rightWing(_ activity: NotchActivity) -> some View {
        switch activity {
        case .level(_, let value):
            HStack(spacing: 6) {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.2))
                        Capsule().fill(DS.accentLight)
                            .frame(width: proxy.size.width * value)
                    }
                }
                .frame(width: 58, height: 4)
                Text("\(Int((value * 100).rounded()))")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .frame(width: 24, alignment: .trailing)
            }
            .accessibilityValue("\(Int((value * 100).rounded())) percent")
        case .power(let state):
            if let percent = state.percent {
                Text("\(percent)%")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .monospacedDigit()
            }
        case .screenshot:
            Text("Saved")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.7))
        case .download(let url):
            Text(url.lastPathComponent)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.8))
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }

    static func levelSymbol(_ action: TrackpadEdgeAction, value: Double) -> String {
        switch action {
        case .brightness: return value < 0.34 ? "sun.min.fill" : "sun.max.fill"
        case .volume, .off:
            if value == 0 { return "speaker.slash.fill" }
            return value < 0.34
                ? "speaker.wave.1.fill"
                : value < 0.67 ? "speaker.wave.2.fill" : "speaker.wave.3.fill"
        }
    }
}

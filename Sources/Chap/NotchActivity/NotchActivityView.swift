import AppKit
import SwiftUI

/// 노치 활동 창이 그리는 상태. 컨트롤러(메인 스레드)가 바꾼다.
final class NotchActivityModel: ObservableObject {
    @Published var activity: NotchActivity?
    /// 펼쳐져 있는지. false로 바뀌면 노치 폭으로 접히며 사라진다.
    @Published var isExpanded = false
    /// 마우스가 올라가 있는지. 파일 알림은 그동안 아래로 늘어나 단추를 보이고 사라지지 않는다.
    @Published var isHovered = false
    /// 마우스가 들어오고 나갈 때(컨트롤러가 사라지는 시각을 미루거나 다시 잡는다).
    var onHoverChange: (Bool) -> Void = { _ in }
    /// 단추를 눌렀을 때.
    var onOpen: (URL) -> Void = { _ in }
    var onReveal: (URL) -> Void = { _ in }
}

/// 노치 양옆으로 펼쳐지는 검정 섬. 가운데는 하드웨어 노치와 이어지고, 양끝 위 모서리는 Drop·Timer 배지와
/// 같은 오목 플레어로 메뉴 막대에 합류한다. 날개 폭은 내용에 맞춘다(작은 정보는 작게): 메뉴 막대를 덜 가린다.
/// 스크린샷·다운로드는 마우스를 올리면 아래로 조금 늘어나 Open·Show in Finder를 보인다.
struct NotchActivityView: View {
    @ObservedObject var model: NotchActivityModel
    let notchWidth: CGFloat
    let notchHeight: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let flare = NotchGeometry.badgeFlareRadius
    /// 날개 안쪽 여백: 바깥(플레어 쪽) 12pt, 노치 쪽 8pt.
    private static let outerPadding: CGFloat = 12
    private static let innerPadding: CGFloat = 8
    /// 날개 내용의 최대 폭(다운로드 파일 이름이 가장 길다). 창 크기를 정한다.
    private static let maximumWingContent: CGFloat = 120
    /// 파일 알림에 마우스를 올리면 아래로 늘어나는 높이(단추 한 줄).
    static let actionsHeight: CGFloat = 30

    /// 창 크기: 가장 넓은 날개가 들어가는 폭. 파일 알림은 단추 줄 높이까지.
    static func size(notchWidth: CGFloat, notchHeight: CGFloat, hasActions: Bool) -> CGSize {
        let wing = maximumWingContent + outerPadding + innerPadding + flare
        return CGSize(
            width: notchWidth + 2 * wing,
            height: notchHeight + (hasActions ? actionsHeight : 0))
    }

    private var showsActions: Bool {
        model.isExpanded && model.isHovered && model.activity.map(Self.hasActions) == true
    }

    static func hasActions(_ activity: NotchActivity) -> Bool {
        activity.kind == .screenshot || activity.kind == .download
    }

    var body: some View {
        let widths = model.activity.map(Self.wingContentWidths) ?? (left: 0, right: 0)
        let left = model.isExpanded ? widths.left + Self.outerPadding + Self.innerPadding : 0
        let right = model.isExpanded ? widths.right + Self.outerPadding + Self.innerPadding : 0
        let height = notchHeight + (showsActions ? Self.actionsHeight : 0)
        ZStack(alignment: .top) {
            island(left: left, right: right, height: height)
            content(left: left, right: right)
                .opacity(model.isExpanded ? 1 : 0)
        }
        // 노치가 창 가운데에 오도록, 좌우 날개 폭 차이만큼 섬을 옮긴다.
        .offset(x: (right - left) / 2)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .animation(
            reduceMotion
                ? .easeOut(duration: 0.15) : .spring(response: 0.38, dampingFraction: 0.82),
            value: model.isExpanded
        )
        .animation(.easeOut(duration: 0.2), value: model.activity?.kind)
        .animation(.easeOut(duration: 0.18), value: showsActions)
    }

    /// 가운데(노치 쪽)가 직선인 배지 두 쪽을 좌우로 붙인 모양. 펼쳐지면 양쪽이 날개 폭만큼 자란다.
    private func island(left: CGFloat, right: CGFloat, height: CGFloat) -> some View {
        let radius =
            height > notchHeight ? NotchGeometry.dockBottomRadius : NotchGeometry.badgeCornerRadius
        return HStack(spacing: 0) {
            NotchBadgeShape(flareRadius: Self.flare, bottomCornerRadius: radius)
                .fill(Color.black)
                .scaleEffect(x: -1, y: 1)
                .frame(width: notchWidth / 2 + left + Self.flare)
            NotchBadgeShape(flareRadius: Self.flare, bottomCornerRadius: radius)
                .fill(Color.black)
                .frame(width: notchWidth / 2 + right + Self.flare)
        }
        .frame(height: height)
    }

    @ViewBuilder
    private func content(left: CGFloat, right: CGFloat) -> some View {
        if let activity = model.activity {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    leftWing(activity)
                        .lineLimit(1)
                        .padding(.leading, Self.outerPadding)
                        .padding(.trailing, Self.innerPadding)
                        .frame(width: left, alignment: .leading)
                    Color.clear.frame(width: notchWidth)
                    rightWing(activity)
                        .lineLimit(1)
                        .padding(.leading, Self.innerPadding)
                        .padding(.trailing, Self.outerPadding)
                        .frame(width: right, alignment: .trailing)
                }
                .frame(height: notchHeight)
                .clipped()
                if showsActions, case .screenshot(let url) = activity {
                    actions(url)
                } else if showsActions, case .download(let url) = activity {
                    actions(url)
                }
            }
            .padding(.horizontal, Self.flare)
            .foregroundColor(.white)
            .contentShape(Rectangle())
            .onHover { hovering in
                model.isHovered = hovering
                model.onHoverChange(hovering)
            }
            .accessibilityElement(children: .contain)
            .id(activity.kind)
            .transition(.opacity)
        }
    }

    private func actions(_ url: URL) -> some View {
        HStack(spacing: 8) {
            ActivityButton(title: "Open") { model.onOpen(url) }
            ActivityButton(title: "Show in Finder") { model.onReveal(url) }
        }
        .frame(height: Self.actionsHeight - 6)
        .padding(.bottom, 6)
        .transition(.opacity)
    }

    // MARK: Wings

    /// 날개 내용 폭(여백 제외). 글자는 실제 글꼴로 재서 작은 정보는 작게 펼친다.
    static func wingContentWidths(_ activity: NotchActivity) -> (left: CGFloat, right: CGFloat) {
        // Label: 아이콘(배터리 기호는 22pt 남짓) + 기본 간격 8pt + 글자. 넉넉히 재 잘리지 않게 한다.
        let label = { (text: String) in 22 + 8 + width(text, size: 12, weight: .semibold) + 2 }
        switch activity {
        case .level:
            return (16, 56 + 6 + 24)
        case .power(let state):
            // 꽂혀 있지만 충전하지 않으면(가득 참·최적화 충전) 글자 없이 아이콘만.
            let left = powerTitle(state).map(label) ?? 22
            return (left, state.percent == nil ? 0 : width("100%", size: 12, weight: .semibold) + 4)
        case .screenshot(let url):
            return (label(captureTitle(url)), width("Saved", size: 12, weight: .medium))
        case .download(let url):
            return (
                label("Downloaded"),
                min(maximumWingContent, width(url.lastPathComponent, size: 11, weight: .medium))
            )
        }
    }

    private static func width(_ text: String, size: CGFloat, weight: NSFont.Weight) -> CGFloat {
        let font = NSFont.systemFont(ofSize: size, weight: weight)
        return ceil((text as NSString).size(withAttributes: [.font: font]).width)
    }

    /// 스크린샷 폴더에 새로 온 파일의 이름표. 화면 녹화는 따로 부른다.
    private static func captureTitle(_ url: URL) -> String {
        ScreenshotShelfPolicy.isMovie(fileName: url.lastPathComponent)
            ? "Recording" : "Screenshot"
    }

    private static func powerTitle(_ state: PowerState) -> String? {
        guard state.isPluggedIn else { return "On Battery" }
        return state.isCharging ? "Charging" : nil
    }

    @ViewBuilder
    private func leftWing(_ activity: NotchActivity) -> some View {
        switch activity {
        case .level(let action, let value):
            Image(systemName: Self.levelSymbol(action, value: value))
                .font(.system(size: 13, weight: .semibold))
                .frame(width: 16)
                .contentTransition(.symbolEffect(.replace))
                .accessibilityLabel(action.title)
        case .power(let state):
            HStack(spacing: 8) {
                Image(systemName: state.symbolName)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundColor(state.isPluggedIn ? .green : .white)
                if let title = Self.powerTitle(state) {
                    Text(title)
                }
            }
            .font(.system(size: 12, weight: .semibold))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Self.powerTitle(state) ?? "Power Adapter")
        case .screenshot(let url):
            Label(
                Self.captureTitle(url),
                systemImage: ScreenshotShelfPolicy.isMovie(fileName: url.lastPathComponent)
                    ? "record.circle" : "camera.viewfinder"
            )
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
            let percent = Int((value * 100).rounded())
            HStack(spacing: 6) {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.2))
                        Capsule().fill(DS.accentLight)
                            .frame(width: proxy.size.width * value)
                    }
                }
                .frame(width: 56, height: 4)
                // 손가락을 따라 막대가 미끄러지고 숫자는 자리마다 굴러간다.
                .animation(.easeOut(duration: 0.12), value: value)
                Text("\(percent)")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(value: Double(percent)))
                    .animation(.easeOut(duration: 0.12), value: percent)
                    .frame(width: 24, alignment: .trailing)
            }
            .accessibilityValue("\(percent) percent")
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

/// 섬 아래 단추. 검정 위 옅은 캡슐, 마우스를 올리면 조금 밝아진다.
private struct ActivityButton: View {
    let title: String
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .frame(maxHeight: .infinity)
                .background(Capsule().fill(Color.white.opacity(isHovered ? 0.24 : 0.14)))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

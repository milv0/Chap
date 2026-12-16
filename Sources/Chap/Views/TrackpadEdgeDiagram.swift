import SwiftUI

/// Settings → Trackpad의 트랙패드 그림. 왼쪽·오른쪽 가장자리 띠를 눌러 맡길 일을 고르고,
/// 띠 폭은 Touch Guard에 따라 바뀌어 "얼마나 가장자리에 붙여야 하는지"를 보여 준다.
/// 바깥 화살표는 손가락이 트랙패드 밖에서 들어와야 한다는 뜻이다.
struct TrackpadEdgeDiagram: View {
    @Binding var leftEdge: TrackpadEdgeAction
    @Binding var rightEdge: TrackpadEdgeAction
    let touchGuard: TrackpadTouchGuard
    let zone: TrackpadEdgeZone
    let actions: [TrackpadEdgeAction]

    static let padSize = CGSize(width: 300, height: 188)

    /// 그림에서 띠 폭. 실제 폭(1~2%)은 너무 좁아 보이지 않으므로 단계만 구분되게 키운다.
    private var stripWidth: CGFloat {
        switch touchGuard {
        case .light: return 52
        case .standard: return 40
        case .strong: return 28
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            EntryArrow(edge: .left, isActive: leftEdge != .off)
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(DS.border, lineWidth: 1)
                Text("Trackpad")
                    .font(DS.captionFont)
                    .foregroundColor(DS.textTertiary)
                HStack(spacing: 0) {
                    EdgeStrip(
                        edge: .left, action: $leftEdge, actions: actions, width: stripWidth,
                        zone: zone)
                    Spacer(minLength: 0)
                    EdgeStrip(
                        edge: .right, action: $rightEdge, actions: actions, width: stripWidth,
                        zone: zone)
                }
                .padding(4)
            }
            .frame(width: Self.padSize.width, height: Self.padSize.height)
            .animation(.easeOut(duration: 0.2), value: touchGuard)
            .animation(.easeOut(duration: 0.2), value: zone)
            EntryArrow(edge: .right, isActive: rightEdge != .off)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }
}

/// 가장자리 띠 하나. 누르면 Off·Volume·Brightness 메뉴가 열린다.
private struct EdgeStrip: View {
    let edge: TrackpadEdge
    @Binding var action: TrackpadEdgeAction
    let actions: [TrackpadEdgeAction]
    let width: CGFloat
    let zone: TrackpadEdgeZone
    @State private var isHovered = false
    @State private var isChoosing = false

    private var symbol: String? {
        switch action {
        case .off: return nil
        case .volume: return "speaker.wave.2.fill"
        case .brightness: return "sun.max.fill"
        }
    }

    private var isOn: Bool { action != .off }

    /// 띠가 차지하는 높이(트랙패드 안쪽 높이 기준). 시작할 수 있는 범위만 띠로 그린다.
    private static let innerHeight = TrackpadEdgeDiagram.padSize.height - 8

    var body: some View {
        let range = zone.startRange
        VStack(spacing: 0) {
            Spacer(minLength: 0)
                .frame(height: (1 - range.upperBound) * Self.innerHeight)
            strip(height: (range.upperBound - range.lowerBound) * Self.innerHeight)
            Spacer(minLength: 0)
        }
        .frame(height: Self.innerHeight)
    }

    private func strip(height: CGFloat) -> some View {
        Button {
            isChoosing = true
        } label: {
            label(height: height)
        }
        .buttonStyle(.plain)
        .popover(isPresented: $isChoosing, arrowEdge: edge == .left ? .trailing : .leading) {
            chooser
        }
        .onHover { isHovered = $0 }
        .help("\(edge == .left ? "Left" : "Right") edge: \(action.title). Click to change.")
        .accessibilityLabel(edge == .left ? "Left edge" : "Right edge")
        .accessibilityValue(action.title)
    }

    /// 고르는 창: 일 이름 목록. 고르면 바로 닫힌다.
    private var chooser: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(edge == .left ? "Left Edge" : "Right Edge")
                .font(DS.captionFont.weight(.semibold))
                .foregroundColor(DS.textSecondary)
            Picker(edge == .left ? "Left Edge" : "Right Edge", selection: $action) {
                ForEach(actions, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.radioGroup)
            .labelsHidden()
            .onChange(of: action) { _, _ in isChoosing = false }
        }
        .padding(12)
    }

    private func label(height: CGFloat) -> some View {
        VStack(spacing: 8) {
            Image(systemName: "chevron.up")
                .font(.system(size: 10, weight: .bold))
                .opacity(isOn ? 0.7 : 0)
            Group {
                if let symbol {
                    Image(systemName: symbol).font(.system(size: 15, weight: .semibold))
                } else {
                    Text("Off").font(DS.captionFont.weight(.medium))
                }
            }
            .frame(height: 18)
            Image(systemName: "chevron.down")
                .font(.system(size: 10, weight: .bold))
                .opacity(isOn ? 0.7 : 0)
        }
        .foregroundColor(isOn ? DS.accent : DS.textTertiary)
        .frame(width: width, height: height)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isOn ? DS.accentSurface : Color.primary.opacity(isHovered ? 0.06 : 0.03))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(
                    isOn ? DS.accent.opacity(isHovered ? 0.8 : 0.45) : DS.border,
                    style: StrokeStyle(lineWidth: 1, dash: isOn ? [] : [4, 3]))
        )
        .contentShape(Rectangle())
    }
}

/// 트랙패드 바깥에서 가장자리로 들어오는 손가락 방향.
private struct EntryArrow: View {
    let edge: TrackpadEdge
    let isActive: Bool

    var body: some View {
        Image(systemName: edge == .left ? "arrow.right" : "arrow.left")
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(isActive ? DS.accent : DS.textTertiary)
            .opacity(isActive ? 0.8 : 0.35)
            .frame(width: 18)
            .accessibilityHidden(true)
    }
}

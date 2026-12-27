import Cocoa
import SwiftUI

// MARK: - Design Tokens

enum DS {
    static let padding: CGFloat = 20
    static let paddingSmall: CGFloat = 12
    static let spacing: CGFloat = 16
    static let spacingSmall: CGFloat = 8
    /// 항목 설정 입력칸(Name·URL·Shortcut 등) 안쪽 여백과 모서리. 한 줄 입력이라 낮게 둔다(약 28pt).
    static let fieldPaddingH: CGFloat = 10
    static let fieldPaddingV: CGFloat = 6
    static let fieldRadius: CGFloat = 7
    static let radius: CGFloat = 12
    static let radiusSmall: CGFloat = 8

    /// 지금 고른 앱 대표 색. AppDelegate가 config를 읽거나 저장할 때, 설정 화면이 점을 누를 때 바꾼다.
    /// 메인 스레드에서만 읽고 쓴다. 아래 accent 계열은 모두 이 값에서 나온다.
    static var accentChoice: AccentColorChoice = .default

    static var accentHex: String { accentChoice.hex }
    static var accent: Color { Color(nsColor: accentNSColor) }
    /// 같은 accent의 AppKit 색 (상태바 아이콘·HUD처럼 NSColor가 필요한 자리).
    static var accentNSColor: NSColor { nsColor(hex: accentChoice.hex) }
    static var accentSoft: Color { accent.opacity(0.08) }
    /// 밝은 대표 색(블루는 #89A3FF, 웹 `--blue-light`). 검정 노치 띠 위 아이콘처럼 어두운 바탕에서
    /// 진한 액센트보다 부드럽게 읽힌다.
    static var accentLight: Color { Color(nsColor: nsColor(hex: accentChoice.lightHex)) }

    /// 글자에 쓰는 대표 색. 진한 액센트는 어두운 바탕의 작은 글자로 읽기 어려워(블루 약 3.5:1)
    /// 다크에서만 밝은 변형을 쓴다. 면·테두리·다이얼은 `accent` 그대로다.
    static var accentText: Color {
        let base = accentNSColor
        let light = nsColor(hex: accentChoice.lightHex)
        return Color(
            nsColor: NSColor(name: nil) { appearance in
                appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? light : base
            })
    }

    /// "#RRGGBB"를 sRGB NSColor로. 형식이 틀리면 기본 블루.
    static func nsColor(hex: String) -> NSColor {
        let rgb =
            Config.notchPanelColorComponents(hex)
            ?? Config.notchPanelColorComponents(AccentColorChoice.default.hex)
        return NSColor(
            srgbRed: CGFloat(rgb?.red ?? 0), green: CGFloat(rgb?.green ?? 0),
            blue: CGFloat(rgb?.blue ?? 0), alpha: 1)
    }

    /// 노치 아이콘 색. 대표 블루를 연하게 쓴다: 어두운 바탕은 밝은 블루, 밝은 바탕은 액센트 75%.
    /// 제목 글자는 중립 회색 그대로 두고 아이콘만 물들여, 파란색이 내용과 경쟁하지 않게 한다.
    static func notchIconColor(onDarkBackground: Bool) -> Color {
        onDarkBackground ? accentLight.opacity(0.9) : accent.opacity(0.75)
    }

    /// 검정 노치 띠 위 위젯 아이콘(Drop·Mirror·Quick Note) 색. 하드웨어 노치와 이어지는 띠라
    /// 흰색을 쓰고, 호버 시 한 단계 밝아진다. 켜진 도구만 액센트 블루로 바뀐다.
    /// 검정 띠 아이콘(접힌 선반, Drop 상자, Mirror, Quick Note) 공용 글꼴. 크기와 굵기를 하나로 맞춰
    /// 노치 양쪽 아이콘이 같은 무게로 보이게 한다.
    static let notchStripIconFont = Font.system(size: 14, weight: .medium)

    static func notchStripIconColor(isHovered: Bool = false) -> Color {
        .white.opacity(isHovered ? 1 : 0.85)
    }
    /// 강조 입력면. 라이트/다크 모두에서 대비가 유지되도록 고정 RGB 대신 accent 틴트를 쓴다.
    static var accentSurface: Color { accent.opacity(0.12) }
    static let cardBg = Color(.controlBackgroundColor)
    static let surfaceBg = Color(.windowBackgroundColor)
    static let textPrimary = Color(.labelColor)
    static let textSecondary = Color(.secondaryLabelColor)
    static let textTertiary = Color(.tertiaryLabelColor)
    static let border = Color(.separatorColor)
    static let danger = Color(red: 235 / 255, green: 68 / 255, blue: 68 / 255)

    static let titleFont = Font.system(size: 22, weight: .bold, design: .rounded)
    static let headlineFont = Font.system(size: 15, weight: .semibold)
    static let bodyFont = Font.system(size: 13)
    static let captionFont = Font.system(size: 11)

    // 노치 글자 체계: 세 단계만 쓴다 (HIG macOS Body 13 / Subheadline 11 / Footnote 10).
    /// 목록·메모 본문.
    static let notchBody = Font.system(size: 13)
    /// 목록 줄 이름(Sites·Finder·Downloads). 모든 목록이 같은 크기라 칸끼리 한 표처럼 읽힌다.
    static let notchRowName = Font.system(size: notchRowNameSize)
    static let notchRowNameSize: CGFloat = 12
    /// 목록 줄 앞 아이콘 한 변(Downloads 파일 아이콘). 줄 높이 26pt = 아이콘 16 + 위아래 5.
    static let notchRowIconSize: CGFloat = 16
    /// 섹션 제목·키캡.
    static let notchLabel = Font.system(size: 11, weight: .semibold)
    /// 저장 시각·아이콘 배지 같은 보조 정보. 노치의 최소 글자 크기.
    static let notchMeta = Font.system(size: 10, weight: .medium)
    /// 섹션 제목 줄 높이. 제목 옆 키캡 유무와 관계없이 모든 칸의 첫 줄이 맞는다.
    static let notchHeaderHeight: CGFloat = 16
    /// 노치 위젯 칸 사이 간격. 구분선 없이 간격과 칸 제목만으로 칸을 나눈다.
    static let notchColumnGap: CGFloat = 28
    static let monoFont = Font.system(size: 12, design: .monospaced)
}

// MARK: - Reusable Layout Components

struct CardSection<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(DS.padding)
            .background(DS.cardBg)
            .clipShape(RoundedRectangle(cornerRadius: DS.radius))
    }
}

struct PrimaryButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(DS.accent)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }
}

struct ToolbarIconButton: View {
    let icon: String
    let color: Color
    let accessibilityLabel: String
    let action: () -> Void
    var disabled: Bool = false
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(disabled ? DS.textTertiary : color)
                .frame(width: 26, height: 26)
                .background(
                    isHovered && !disabled
                        ? DS.border.opacity(0.4)
                        : Color.clear
                )
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .onHover { hovering in isHovered = hovering && !disabled }
        .accessibilityLabel(accessibilityLabel)
    }
}

// MARK: - 마스코트 잉크

extension Color {
    /// `ChapMascot.rgb`에서 만든 SwiftUI 색.
    init(_ rgb: ChapMascot.RGB) {
        self.init(red: rgb.red, green: rgb.green, blue: rgb.blue)
    }
}

extension NSColor {
    /// `ChapMascot.rgb`에서 만든 AppKit 색.
    convenience init(_ rgb: ChapMascot.RGB) {
        self.init(red: rgb.red, green: rgb.green, blue: rgb.blue, alpha: 1)
    }
}

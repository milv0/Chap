import Foundation

/// 앱 대표 색 선택지 (Settings → General → Accent Color). rawValue가 config JSON에 저장된다.
/// 선언 순서가 설정 화면의 점 순서다. 기본은 지금까지 쓰던 Chap 블루.
///
/// 대표 색은 버튼·선택 표시·노치 아이콘·Keep Awake처럼 앱이 강조하는 자리만 물들인다.
/// 물범과 물 색(캐릭터), 앱 아이콘, Notch Glow 팔레트, Quick Note 무지개 점은 바뀌지 않는다.
public enum AccentColorChoice: String, Codable, CaseIterable, Sendable {
    case blue
    case purple
    case pink
    /// 크림슨. 위험 빨강(`DS.danger` #EB4444)과 헷갈리지 않게 더 깊고 차가운 빨강을 쓴다.
    /// rawValue는 처음 저장한 "red" 그대로다.
    case red
    case orange
    case green
    case graphite

    public static let `default`: AccentColorChoice = .blue

    /// 설정 화면 툴팁·VoiceOver 이름.
    public var title: String {
        switch self {
        case .blue: return "Blue"
        case .purple: return "Purple"
        case .pink: return "Pink"
        case .red: return "Crimson"
        case .orange: return "Orange"
        case .green: return "Green"
        case .graphite: return "Graphite"
        }
    }

    /// 기본 강조색. 밝은 설정 창과 검정 노치 양쪽에서 아이콘 최소 대비(3:1)를 넘도록 골랐다
    /// (상대 휘도 0.10~0.30 사이). 블루는 지금까지의 `#3664FF` 그대로다.
    public var hex: String {
        switch self {
        case .blue: return "#3664FF"
        case .purple: return "#8B5CF6"
        case .pink: return "#E64C9A"
        case .red: return "#BE123C"
        case .orange: return "#E8730C"
        case .green: return "#1F9D55"
        case .graphite: return "#6B7280"
        }
    }

    /// 어두운 바탕(검정 노치 띠·다크 패널)의 아이콘에 쓰는 밝은 변형. 블루는 지금까지의 `#89A3FF`.
    public var lightHex: String {
        switch self {
        case .blue: return "#89A3FF"
        case .purple: return "#B9A3FF"
        case .pink: return "#FF9CCB"
        case .red: return "#FF8FA3"
        case .orange: return "#FFB46B"
        case .green: return "#6FD89A"
        case .graphite: return "#B4BAC6"
        }
    }
}

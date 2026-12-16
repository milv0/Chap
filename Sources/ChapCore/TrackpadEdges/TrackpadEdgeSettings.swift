import Foundation

// MARK: - Trackpad Edge Settings

/// 트랙패드 가장자리 한쪽이 맡는 일.
public enum TrackpadEdgeAction: String, Codable, CaseIterable, Sendable {
    case off
    case volume
    case brightness

    public var title: String {
        switch self {
        case .off: return "Off"
        case .volume: return "Volume"
        case .brightness: return "Brightness"
        }
    }
}

/// 손가락을 움직인 만큼 값이 바뀌는 빠르기. 트랙패드 높이 전체를 밀었을 때 바뀌는 비율이다.
public enum TrackpadEdgeSpeed: String, Codable, CaseIterable, Sendable {
    case precise
    case standard
    case fast

    public var title: String {
        switch self {
        case .precise: return "Precise"
        case .standard: return "Standard"
        case .fast: return "Fast"
        }
    }

    /// 트랙패드 높이(0~1) 1만큼 움직였을 때 바뀌는 값(0~1).
    public var gain: Double {
        switch self {
        case .precise: return 0.6
        case .standard: return 1.0
        case .fast: return 1.6
        }
    }
}

/// 손바닥·타이핑 중 닿은 터치를 얼마나 엄격하게 거를지.
public enum TrackpadTouchGuard: String, Codable, CaseIterable, Sendable {
    case light
    case standard
    case strong

    public var title: String {
        switch self {
        case .light: return "Light"
        case .standard: return "Standard"
        case .strong: return "Strong"
        }
    }

    /// 처음 닿은 자리가 가장자리에서 이만큼(트랙패드 폭 비율) 안쪽이어야 시작할 수 있다.
    public var entryStripWidth: Double {
        switch self {
        case .light: return 0.022
        case .standard: return 0.014
        case .strong: return 0.007
        }
    }

    /// 마지막 키 입력 뒤 이 시간(초)이 지나야 시작할 수 있다. 타이핑하다 손바닥이 닿는 경우를 거른다.
    public var typingPause: TimeInterval {
        switch self {
        case .light: return 0.25
        case .standard: return 0.4
        case .strong: return 0.7
        }
    }
}

/// 가장자리에서 시작할 수 있는 높이 범위. 시작만 이 안에서 하면 되고, 움직이는 동안은 벗어나도 된다.
public enum TrackpadEdgeZone: String, Codable, CaseIterable, Sendable {
    case upperHalf
    case full
    case lowerHalf

    public var title: String {
        switch self {
        case .upperHalf: return "Top Half"
        case .full: return "Full"
        case .lowerHalf: return "Bottom Half"
        }
    }

    /// 시작할 수 있는 y 범위(0 아래 ~ 1 위). Full은 가장자리 전체.
    public var startRange: ClosedRange<Double> {
        switch self {
        case .upperHalf: return 0.5...1
        case .full: return 0...1
        case .lowerHalf: return 0...0.5
        }
    }
}

/// 가장자리 조절이 언제 동작하는지.
public enum TrackpadEdgeActivation: String, Codable, CaseIterable, Sendable {
    case off
    case always
    /// ⌥를 누른 채 가장자리로 들어올 때만 시작한다. 시작한 뒤에는 ⌥를 떼도 이어진다.
    case holdingOption

    public var title: String {
        switch self {
        case .off: return "Off"
        case .always: return "Always"
        case .holdingOption: return "Hold ⌥"
        }
    }
}

/// Settings → Trackpad. 기본은 꺼짐: 비공개 트랙패드 인터페이스를 쓰고 손바닥 오작동 위험이 있어
/// 사용자가 직접 켠다. 알 수 없는 값은 기본값으로 읽어 설정 전체가 거부되지 않게 한다(FLOW 첫 불변 규칙).
public struct TrackpadEdgeSettings: Codable, Equatable, Sendable {
    public var activation: TrackpadEdgeActivation
    public var leftEdge: TrackpadEdgeAction
    public var rightEdge: TrackpadEdgeAction
    public var speed: TrackpadEdgeSpeed
    public var touchGuard: TrackpadTouchGuard
    public var zone: TrackpadEdgeZone
    public var showsHUD: Bool
    public var playsHaptics: Bool

    public static let `default` = TrackpadEdgeSettings()

    private enum CodingKeys: String, CodingKey {
        case activation
        /// 개발 중 쓰던 켜기 값. 읽기만 한다.
        case legacyEnabled = "enabled"
        case leftEdge, rightEdge, speed, touchGuard, zone
        case showsHUD = "hud"
        case playsHaptics = "haptics"
    }

    public init(
        activation: TrackpadEdgeActivation = .off,
        leftEdge: TrackpadEdgeAction = .brightness,
        rightEdge: TrackpadEdgeAction = .volume,
        speed: TrackpadEdgeSpeed = .standard,
        touchGuard: TrackpadTouchGuard = .standard,
        zone: TrackpadEdgeZone = .full,
        showsHUD: Bool = true,
        playsHaptics: Bool = true
    ) {
        self.activation = activation
        self.leftEdge = leftEdge
        self.rightEdge = rightEdge
        self.speed = speed
        self.touchGuard = touchGuard
        self.zone = zone
        self.showsHUD = showsHUD
        self.playsHaptics = playsHaptics
    }

    public init(from decoder: Decoder) throws {
        let fallback = Self.default
        guard let container = try? decoder.container(keyedBy: CodingKeys.self) else {
            self = fallback
            return
        }
        func bool(_ key: CodingKeys, _ defaultValue: Bool) -> Bool {
            (try? container.decodeIfPresent(Bool.self, forKey: key)).flatMap { $0 } ?? defaultValue
        }
        func choice<T: RawRepresentable>(_ key: CodingKeys, _ defaultValue: T) -> T
        where T.RawValue == String {
            (try? container.decodeIfPresent(String.self, forKey: key))
                .flatMap { $0 }.flatMap(T.init(rawValue:)) ?? defaultValue
        }
        let legacy: TrackpadEdgeActivation = bool(.legacyEnabled, false) ? .always : .off
        activation = choice(.activation, legacy)
        leftEdge = choice(.leftEdge, fallback.leftEdge)
        rightEdge = choice(.rightEdge, fallback.rightEdge)
        speed = choice(.speed, fallback.speed)
        touchGuard = choice(.touchGuard, fallback.touchGuard)
        zone = choice(.zone, fallback.zone)
        showsHUD = bool(.showsHUD, fallback.showsHUD)
        playsHaptics = bool(.playsHaptics, fallback.playsHaptics)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(activation.rawValue, forKey: .activation)
        try container.encode(leftEdge.rawValue, forKey: .leftEdge)
        try container.encode(rightEdge.rawValue, forKey: .rightEdge)
        try container.encode(speed.rawValue, forKey: .speed)
        try container.encode(touchGuard.rawValue, forKey: .touchGuard)
        try container.encode(zone.rawValue, forKey: .zone)
        try container.encode(showsHUD, forKey: .showsHUD)
        try container.encode(playsHaptics, forKey: .playsHaptics)
    }

    /// 한쪽 가장자리가 맡는 일.
    public func action(for edge: TrackpadEdge) -> TrackpadEdgeAction {
        edge == .left ? leftEdge : rightEdge
    }

    /// 꺼져 있지 않은지.
    public var isEnabled: Bool { activation != .off }

    /// 켜져 있고 일을 맡은 가장자리. 비어 있으면 트랙패드를 읽을 필요가 없다.
    public var activeEdges: Set<TrackpadEdge> {
        guard isEnabled else { return [] }
        return Set(TrackpadEdge.allCases.filter { action(for: $0) != .off })
    }
}

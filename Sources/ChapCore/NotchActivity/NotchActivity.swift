import Foundation

// MARK: - Notch Activity

/// 노치 양옆으로 잠깐 펼쳐졌다 접히는 알림 하나. 권한이 필요 없는 일만 담는다.
public enum NotchActivity: Equatable, Sendable {
    /// 트랙패드 가장자리로 음량·밝기를 바꾸는 중. 움직일 때마다 새 값으로 바뀐다.
    case level(TrackpadEdgeAction, value: Double)
    /// 전원을 연결하거나 뺐다.
    case power(PowerState)
    /// 새 스크린샷.
    case screenshot(URL)
    /// 다운로드가 끝났다.
    case download(URL)

    public enum Kind: Sendable {
        case level, power, screenshot, download
    }

    public var kind: Kind {
        switch self {
        case .level: return .level
        case .power: return .power
        case .screenshot: return .screenshot
        case .download: return .download
        }
    }

    /// 보여 주는 시간(초). 음량·밝기는 움직일 때마다 다시 센다.
    public var duration: TimeInterval {
        switch self {
        case .level: return 1.0
        case .power: return 2.5
        case .screenshot: return 3.0
        case .download: return 3.0
        }
    }
}

// MARK: - Queue

/// 한 번에 하나만 보여 주고 나머지는 차례로 기다린다(순수 로직).
/// - 음량·밝기는 늘 바로 보이고, 보이던 다른 알림은 다시 앞줄에 선다(조절이 끝나면 이어서 보인다).
/// - 같은 종류는 하나만 기다린다(전원을 여러 번 꽂았다 빼면 마지막 것만).
/// - 기다리는 줄은 짧게 둔다: 오래된 알림은 의미가 없다.
public struct NotchActivityQueue: Equatable, Sendable {
    public static let maximumPending = 3

    public private(set) var current: NotchActivity?
    public private(set) var currentEnds: Date?
    public private(set) var pending: [NotchActivity] = []

    public init() {}

    /// 알림을 넣는다.
    /// - Returns: 지금 보이는 것이 바뀌었으면 true(화면을 다시 그려야 한다).
    @discardableResult
    public mutating func push(_ activity: NotchActivity, now: Date) -> Bool {
        if activity.kind == .level {
            if let current, current.kind != .level { pending.insert(current, at: 0) }
            trimPending()
            show(activity, now: now)
            return true
        }
        guard let current else {
            show(activity, now: now)
            return true
        }
        if current.kind == activity.kind, current.kind != .level {
            show(activity, now: now)
            return true
        }
        pending.removeAll { $0.kind == activity.kind }
        pending.append(activity)
        trimPending()
        return false
    }

    /// 시간이 지난 알림을 치우고 다음 것을 꺼낸다.
    /// - Returns: 지금 보이는 것이 바뀌었으면 true.
    @discardableResult
    public mutating func advance(now: Date) -> Bool {
        guard let currentEnds, now >= currentEnds else { return false }
        if pending.isEmpty {
            current = nil
            self.currentEnds = nil
        } else {
            show(pending.removeFirst(), now: now)
        }
        return true
    }

    /// 지금 보이는 것을 이 시각까지 남긴다(마우스가 올라갔다 나갔을 때). 이미 더 늦게 끝나면 그대로.
    public mutating func extendCurrent(until date: Date) {
        guard current != nil else { return }
        currentEnds = max(currentEnds ?? date, date)
    }

    /// 모두 치운다(도커가 열리거나 화면이 바뀔 때).
    public mutating func clear() {
        current = nil
        currentEnds = nil
        pending.removeAll()
    }

    private mutating func show(_ activity: NotchActivity, now: Date) {
        current = activity
        currentEnds = now.addingTimeInterval(activity.duration)
    }

    private mutating func trimPending() {
        if pending.count > Self.maximumPending {
            pending.removeLast(pending.count - Self.maximumPending)
        }
    }
}

// MARK: - Power

/// 전원 상태. 공개 IOKit 전원 정보(`IOPSCopyPowerSourcesInfo`)에서 읽는다.
public struct PowerState: Equatable, Sendable {
    public var isPluggedIn: Bool
    public var isCharging: Bool
    /// 배터리 %(0~100). 배터리가 없는 Mac이면 nil.
    public var percent: Int?

    public init(isPluggedIn: Bool, isCharging: Bool, percent: Int?) {
        self.isPluggedIn = isPluggedIn
        self.isCharging = isCharging
        self.percent = percent.map { min(100, max(0, $0)) }
    }

    /// 알릴 만한 변화인지: 전원을 꽂거나 뺐을 때만. %·충전 중 변화는 알리지 않는다.
    /// 배터리가 없는 Mac(데스크톱)은 알리지 않는다.
    public static func isWorthShowing(from previous: PowerState?, to current: PowerState) -> Bool {
        guard let previous, current.percent != nil else { return false }
        return previous.isPluggedIn != current.isPluggedIn
    }

    /// "Charging · 82%", "On Battery · 64%", 배터리가 가득 찼으면 "Charged".
    public var label: String {
        guard let percent else { return isPluggedIn ? "Power Adapter" : "On Battery" }
        if isPluggedIn {
            if percent >= 100 || !isCharging { return "Charged · \(percent)%" }
            return "Charging · \(percent)%"
        }
        return "On Battery · \(percent)%"
    }

    /// 배터리 아이콘(SF Symbol). 꽂혀 있으면 번개.
    public var symbolName: String {
        if isPluggedIn { return "battery.100percent.bolt" }
        switch percent ?? 100 {
        case ..<13: return "battery.0percent"
        case ..<38: return "battery.25percent"
        case ..<63: return "battery.50percent"
        case ..<88: return "battery.75percent"
        default: return "battery.100percent"
        }
    }
}

// MARK: - Settings

/// Settings → Notch → Notch Activity. 무엇이 생기면 노치 양옆으로 잠깐 알려 줄지.
/// 음량·밝기 막대는 Trackpad 탭의 Level Bar를 따른다. 알 수 없는 값은 기본값으로 읽는다.
public struct NotchActivitySettings: Codable, Equatable, Sendable {
    public var power: Bool
    public var screenshots: Bool
    public var downloads: Bool

    public static let `default` = NotchActivitySettings()

    public init(power: Bool = true, screenshots: Bool = true, downloads: Bool = true) {
        self.power = power
        self.screenshots = screenshots
        self.downloads = downloads
    }

    private enum CodingKeys: String, CodingKey {
        case power, screenshots, downloads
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
        power = bool(.power, fallback.power)
        screenshots = bool(.screenshots, fallback.screenshots)
        downloads = bool(.downloads, fallback.downloads)
    }
}

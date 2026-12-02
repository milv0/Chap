import Foundation

/// 노치 빛이 한 번 빛나는 순간. 순간마다 길이와 굵기가 다르다. 노치는 계속 켜 두지 않고 이 순간에만 빛난다.
public enum NotchGlowMoment: Equatable, Sendable {
    /// 설정에서 켜거나 색을 바꿀 때 미리 보기. 실제로 가장 자주 보는 시작 빛과 같은 길이·굵기다.
    case preview
    /// Keep Awake나 Timer가 시작됐다.
    case started
    /// Keep Awake가 끝났거나 Timer를 멈췄다. 시작보다 짧고 가늘다.
    case ended
    /// Timer가 다 됐다. 가장 밝고 길다.
    case timerFinished
    /// 노치에 놓인 선반 폴더에 새 스크린샷·다운로드가 들어왔다.
    case arrival
    /// 런처 창이 제자리에 맞춰졌다. 가장 짧다.
    case snap
    /// 매시 정각이 됐다. 시작 빛과 같은 길이·굵기로, 소리 없이 시간이 지났음을 알린다.
    case hourly

    /// 보이는 시간(초). Keep Awake 시작·끝은 소리와 중앙 HUD(약 2.7초)가 함께 나오므로 노치 빛은 짧은 보조 신호다.
    public var duration: Double {
        switch self {
        case .preview, .started, .hourly: return 1.4
        case .ended, .snap: return 1.1
        case .timerFinished: return 2.6
        case .arrival: return 1.6
        }
    }

    /// 가장 안쪽 띠 두께(pt).
    public var lineWidth: Double {
        switch self {
        case .preview, .started, .arrival, .hourly: return 4
        case .ended, .snap: return 3.5
        case .timerFinished: return 5.5
        }
    }
}

public enum NotchGlowPolicy {
    /// 정각 빛이 늦게 불려도(잠자기·앱 멈춤) 정각으로 인정하는 여유(초). 그보다 늦으면 건너뛴다.
    /// 3시 정각에 자고 3시 27분에 깨어나 빛나면 엉뚱하다.
    public static let hourlyTolerance: TimeInterval = 5

    /// `now` 다음의 정각(분·초 0). 30분·45분 시차 지역도 그 지역 시계의 정각이다.
    public static func nextHour(after now: Date, calendar: Calendar = .current) -> Date {
        calendar.nextDate(
            after: now, matching: DateComponents(minute: 0, second: 0),
            matchingPolicy: .nextTime) ?? now.addingTimeInterval(3600)
    }

    /// 예약한 정각(`target`)에 맞춰 불렸는지. 너무 이르거나(시계를 당긴 경우) 늦으면 false.
    public static func isOnTime(
        target: Date, now: Date, tolerance: TimeInterval = hourlyTolerance
    ) -> Bool {
        abs(now.timeIntervalSince(target)) <= tolerance
    }

    /// 방금 본 가장 새 파일이 "새로 들어온 것"인지. 처음 본 값(`previous` nil)은 아니다.
    /// 오래된 파일이 늦게 옮겨져 들어온 경우(시각이 `freshness`보다 오래됨)도 아니다.
    public static func isNewArrival(
        previous: Date?, newest: Date?, now: Date, freshness: TimeInterval = 120
    ) -> Bool {
        guard let previous, let newest, newest > previous else { return false }
        return now.timeIntervalSince(newest) <= freshness
    }
}

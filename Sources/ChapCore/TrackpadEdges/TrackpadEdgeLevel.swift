import Foundation

// MARK: - Level Mapping

/// 조절 한 번의 값. 시작할 때의 음량·밝기를 기준으로 손가락이 움직인 만큼만 바꿔,
/// 가장자리 어디에서 시작해도 값이 갑자기 튀지 않는다.
public struct TrackpadEdgeLevel: Equatable, Sendable {
    /// 진동을 한 번 주는 간격(값 0~1 기준). 10단계.
    public static let detentStep = 0.1

    public private(set) var value: Double
    public let gain: Double

    public init(startValue: Double, speed: TrackpadEdgeSpeed) {
        value = Self.clamped(startValue)
        gain = speed.gain
    }

    /// 손가락이 `deltaY`(트랙패드 높이 비율, 위가 양수)만큼 움직인 뒤의 값으로 바꾼다.
    /// - Returns: 진동을 줘야 하면 true. 10단계 눈금을 넘었거나 처음 끝(0·1)에 닿았을 때.
    @discardableResult
    public mutating func move(by deltaY: Double) -> Bool {
        let previous = value
        value = Self.clamped(value + deltaY * gain)
        guard value != previous else { return false }
        let reachedEnd = value == 0 || value == 1
        let previousStep = (previous / Self.detentStep).rounded(.down)
        let currentStep = (value / Self.detentStep).rounded(.down)
        return reachedEnd || previousStep != currentStep
    }

    /// 이 값을 실제로 쓸지. 트랙패드는 초당 100번 가까이 프레임을 보내므로 아주 작은 변화(0.002 미만)는
    /// 건너뛴다. 끝(0·1)에 처음 닿은 값은 꼭 쓰고, 이미 쓴 끝 값은 다시 쓰지 않는다.
    /// 진동은 이 판단과 따로 준다(건너뛰는 프레임에서 눈금을 넘을 수 있다).
    public static func needsWrite(_ value: Double, lastWritten: Double?) -> Bool {
        guard let lastWritten else { return true }
        if value == lastWritten { return false }
        return abs(value - lastWritten) >= 0.002 || value == 0 || value == 1
    }

    public static func clamped(_ value: Double) -> Double {
        guard value.isFinite else { return 0 }
        return min(1, max(0, value))
    }
}

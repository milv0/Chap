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

    public static func clamped(_ value: Double) -> Double {
        guard value.isFinite else { return 0 }
        return min(1, max(0, value))
    }
}

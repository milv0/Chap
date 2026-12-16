import Foundation

// MARK: - Touch Frames

/// 트랙패드의 한쪽 가장자리.
public enum TrackpadEdge: String, CaseIterable, Sendable {
    case left
    case right
}

/// 손가락 하나. 좌표는 트랙패드 기준 0~1(x는 왼쪽→오른쪽, y는 아래→위).
public struct TrackpadTouch: Equatable, Sendable {
    public let id: Int
    public let x: Double
    public let y: Double

    public init(id: Int, x: Double, y: Double) {
        self.id = id
        self.x = x
        self.y = y
    }
}

/// 한 순간 트랙패드에 닿아 있는 손가락 전부.
public struct TrackpadFrame: Equatable, Sendable {
    public let timestamp: TimeInterval
    public let touches: [TrackpadTouch]

    public init(timestamp: TimeInterval, touches: [TrackpadTouch]) {
        self.timestamp = timestamp
        self.touches = touches
    }
}

/// 인식기가 내보내는 일. `moved`의 `deltaY`는 직전 프레임에서 위로 움직인 양(아래면 음수)이다.
public enum TrackpadEdgeEvent: Equatable, Sendable {
    case began(TrackpadEdge)
    case moved(TrackpadEdge, deltaY: Double)
    case ended(TrackpadEdge)
}

// MARK: - Recognizer

/// 가장자리 제스처 판정. 손가락이 노트북 몸체 쪽에서 가장자리로 들어와(가장자리 띠 안에서 처음 닿아)
/// 곧바로 위아래로 미는 것만 받는다. 안쪽에서 시작한 터치, 손가락 여럿, 타이핑 직후 터치는
/// 그 손가락이 떨어질 때까지 무시한다. 시간·하드웨어에 기대지 않는 순수 상태 기계라 그대로 테스트한다.
public struct TrackpadEdgeRecognizer: Sendable {
    /// 판정 기준. 오작동 방지 단계(`TrackpadTouchGuard`)가 띠 폭과 타이핑 대기만 바꾼다.
    public struct Thresholds: Equatable, Sendable {
        /// 처음 닿은 자리가 가장자리에서 이 안쪽이어야 한다(트랙패드 폭 비율).
        public var entryStripWidth: Double
        /// 마지막 키 입력 뒤 이만큼 지나야 시작할 수 있다(초).
        public var typingPause: TimeInterval
        /// 처음 닿은 높이가 이 안이어야 시작할 수 있다(`TrackpadEdgeZone`).
        public var startRange: ClosedRange<Double>
        /// ⌥를 누른 채 시작해야 하는지(`TrackpadEdgeActivation.holdingOption`).
        public var requiresOption: Bool
        /// 시작을 기다리는 동안 가장자리에서 이보다 멀어지면 버린다. 가로 스와이프를 거른다.
        public var entryCorridor: Double = 0.04
        /// 조절하는 동안 가장자리에서 이보다 멀어지면 끝낸다.
        public var controlCorridor: Double = 0.12
        /// 이만큼 위아래로 움직여야 시작한다(트랙패드 높이 비율).
        public var minimumVerticalTravel: Double = 0.02
        /// 시작 전 움직임이 한 방향이어야 하는 비율(순 이동 / 전체 이동). 손바닥 떨림을 거른다.
        public var directionality: Double = 0.75
        /// 처음 닿은 뒤 이 안에 위아래로 움직이지 않으면 버린다(초).
        public var entryTimeout: TimeInterval = 0.5

        public init(
            touchGuard: TrackpadTouchGuard, zone: TrackpadEdgeZone = .full,
            requiresOption: Bool = false
        ) {
            self.requiresOption = requiresOption
            entryStripWidth = touchGuard.entryStripWidth
            typingPause = touchGuard.typingPause
            startRange = zone.startRange
        }
    }

    private enum State: Equatable, Sendable {
        case idle
        /// 가장자리에서 처음 닿았고, 위아래 의도를 기다린다.
        case candidate(Candidate)
        /// 조절 중.
        case active(id: Int, edge: TrackpadEdge, lastY: Double)
        /// 이 손가락(들)이 모두 떨어질 때까지 아무것도 하지 않는다.
        case ignoring(Set<Int>)
    }

    private struct Candidate: Equatable, Sendable {
        let id: Int
        let edge: TrackpadEdge
        let startY: Double
        let startTime: TimeInterval
        var lastY: Double
        var travel: Double
    }

    public var thresholds: Thresholds
    private var state: State = .idle

    public init(thresholds: Thresholds) {
        self.thresholds = thresholds
    }

    /// 조절 중인 가장자리. 없으면 nil.
    public var activeEdge: TrackpadEdge? {
        if case .active(_, let edge, _) = state { return edge }
        return nil
    }

    /// 한 프레임을 처리한다.
    /// - Parameters:
    ///   - secondsSinceKeyPress: 마지막 키 입력 뒤 지난 시간. 키를 읽지 않고 시간만 쓴다.
    ///   - edges: 일을 맡은 가장자리. 빠진 쪽에서 시작한 터치는 받지 않는다.
    ///   - isOptionHeld: 지금 ⌥가 눌려 있는지. `requiresOption`일 때만 본다(시작할 때만).
    public mutating func handle(
        _ frame: TrackpadFrame, secondsSinceKeyPress: TimeInterval, edges: Set<TrackpadEdge>,
        isOptionHeld: Bool = false
    ) -> [TrackpadEdgeEvent] {
        let touches = frame.touches.filter { $0.x.isFinite && $0.y.isFinite }
        let ids = Set(touches.map(\.id))

        // 손가락이 모두 떨어지면 처음으로 돌아간다.
        guard !touches.isEmpty else {
            defer { state = .idle }
            if case .active(_, let edge, _) = state { return [.ended(edge)] }
            return []
        }

        // 손가락이 둘 이상이면 제스처가 아니다. 모두 떨어질 때까지 무시한다.
        guard touches.count == 1, let touch = touches.first else {
            defer { state = .ignoring(ids) }
            if case .active(_, let edge, _) = state { return [.ended(edge)] }
            return []
        }

        switch state {
        case .idle:
            state = begin(touch, at: frame.timestamp, secondsSinceKeyPress, edges, isOptionHeld)
            return []

        case .ignoring(let ignored):
            // 무시하던 손가락이 남아 있으면 계속 무시한다. 새 손가락만 남았으면 새로 판단한다.
            if ignored.contains(touch.id) {
                state = .ignoring(ignored.intersection(ids))
                return []
            }
            state = begin(touch, at: frame.timestamp, secondsSinceKeyPress, edges, isOptionHeld)
            return []

        case .candidate(var candidate):
            guard touch.id == candidate.id else {
                state = .ignoring(ids)
                return []
            }
            if distance(of: touch, from: candidate.edge) > thresholds.entryCorridor
                || frame.timestamp - candidate.startTime > thresholds.entryTimeout
            {
                state = .ignoring(ids)
                return []
            }
            candidate.travel += abs(touch.y - candidate.lastY)
            candidate.lastY = touch.y
            let net = abs(touch.y - candidate.startY)
            guard net >= thresholds.minimumVerticalTravel else {
                state = .candidate(candidate)
                return []
            }
            guard candidate.travel > 0, net / candidate.travel >= thresholds.directionality else {
                state = .ignoring(ids)
                return []
            }
            state = .active(id: touch.id, edge: candidate.edge, lastY: touch.y)
            return [.began(candidate.edge)]

        case .active(let id, let edge, let lastY):
            guard touch.id == id, distance(of: touch, from: edge) <= thresholds.controlCorridor
            else {
                state = .ignoring(ids)
                return [.ended(edge)]
            }
            state = .active(id: id, edge: edge, lastY: touch.y)
            let deltaY = touch.y - lastY
            return deltaY == 0 ? [] : [.moved(edge, deltaY: deltaY)]
        }
    }

    /// 조절 중이면 끝낸다(트랙패드를 다시 열거나 기능을 끌 때).
    public mutating func reset() -> [TrackpadEdgeEvent] {
        defer { state = .idle }
        if case .active(_, let edge, _) = state { return [.ended(edge)] }
        return []
    }

    // MARK: Private

    private func begin(
        _ touch: TrackpadTouch, at time: TimeInterval, _ secondsSinceKeyPress: TimeInterval,
        _ edges: Set<TrackpadEdge>, _ isOptionHeld: Bool
    ) -> State {
        guard secondsSinceKeyPress >= thresholds.typingPause,
            isOptionHeld || !thresholds.requiresOption,
            thresholds.startRange.contains(touch.y),
            let edge = entryEdge(for: touch), edges.contains(edge)
        else { return .ignoring([touch.id]) }
        return .candidate(
            Candidate(
                id: touch.id, edge: edge, startY: touch.y, startTime: time, lastY: touch.y,
                travel: 0))
    }

    private func entryEdge(for touch: TrackpadTouch) -> TrackpadEdge? {
        if touch.x <= thresholds.entryStripWidth { return .left }
        if touch.x >= 1 - thresholds.entryStripWidth { return .right }
        return nil
    }

    private func distance(of touch: TrackpadTouch, from edge: TrackpadEdge) -> Double {
        edge == .left ? touch.x : 1 - touch.x
    }
}

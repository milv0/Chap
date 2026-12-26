import Foundation

// MARK: - Contact Layout

/// MultitouchSupport가 넘기는 손가락 배열을 읽는 규칙. 공개 문서가 없는 구조체라
/// 필요한 네 칸(id·상태·x·y)만 고정 위치에서 읽고 나머지는 보지 않는다.
/// 널리 알려진 두 배치가 이 네 칸과 한 칸 크기(96바이트)에서 일치한다(macOS 26, arm64에서 확인 필요).
public enum TrackpadContactLayout {
    /// 손가락 한 칸의 크기(바이트).
    public static let stride = 96
    static let identifierOffset = 16
    static let stateOffset = 20
    static let xOffset = 32
    static let yOffset = 36
    /// 한 프레임에서 믿을 수 있는 손가락 수의 상한. 넘으면 배치가 어긋난 것으로 보고 버린다.
    public static let maximumContacts = 16

    /// 실제로 닿아 있는 상태값(3 닿는 중·4 닿음·5 떼는 중). 그 밖(6 떼고 머무름·7 범위 밖 등)은
    /// 손가락이 없는 것으로 본다. 6을 넣으면 막 뗀 손가락이 남아 두 손가락으로 잡힌다.
    static let touchingStates: ClosedRange<Int32> = 3...5

    /// 손가락 배열을 터치 목록으로 바꾼다.
    /// - Returns: 손가락이 없으면 빈 배열(모두 뗌). 손가락 수·좌표가 말이 안 되면 nil:
    ///   배치가 어긋난 프레임이라 "모두 뗌"과 구별해 건너뛴다. 빈 배열로 돌려주면 진행 중인 조절이
    ///   끊기고, 무시하던 손바닥이 처음부터 다시 판정된다.
    public static func touches(in buffer: UnsafeRawBufferPointer, count: Int) -> [TrackpadTouch]? {
        guard count > 0 else { return [] }
        guard count <= maximumContacts, buffer.count >= count * stride else { return nil }
        var touches: [TrackpadTouch] = []
        touches.reserveCapacity(count)
        for index in 0..<count {
            let base = index * stride
            let state = buffer.loadUnaligned(fromByteOffset: base + stateOffset, as: Int32.self)
            guard touchingStates.contains(state) else { continue }
            let id = buffer.loadUnaligned(fromByteOffset: base + identifierOffset, as: Int32.self)
            let x = Double(buffer.loadUnaligned(fromByteOffset: base + xOffset, as: Float.self))
            let y = Double(buffer.loadUnaligned(fromByteOffset: base + yOffset, as: Float.self))
            guard isPlausible(x), isPlausible(y) else { return nil }
            touches.append(TrackpadTouch(id: Int(id), x: min(1, max(0, x)), y: min(1, max(0, y))))
        }
        return touches
    }

    private static func isPlausible(_ value: Double) -> Bool {
        value.isFinite && value >= -0.05 && value <= 1.05
    }
}

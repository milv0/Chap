import Foundation

/// 내장 트랙패드의 손가락 좌표. 공개 API가 없어 비공개 MultitouchSupport를 실행 중에만 불러온다
/// (앱에 링크하지 않는다). 불러오지 못하거나 장치가 없으면 `start`가 false를 돌려주고 기능만 꺼진다.
/// 권한은 묻지 않는다. 좌표만 읽고 저장하지 않는다.
///
/// 프레임 콜백은 문서에 없는 스레드에서 온다. 여기서는 값만 복사해 `handler`에 넘기고, 받는 쪽이
/// 자기 직렬 큐로 옮긴다(FLOW I27). 콜백에 문맥 포인터가 없어 처리기는 한 번에 하나만 둔다.
final class MultitouchSource {
    typealias FrameHandler = (TrackpadFrame) -> Void

    // MARK: Private framework

    private typealias DeviceRef = UnsafeMutableRawPointer
    private typealias ContactCallback =
        @convention(c) (DeviceRef?, UnsafeMutableRawPointer?, Int32, Double, Int32) -> Int32
    private typealias CreateDefault = @convention(c) () -> DeviceRef?
    private typealias Register = @convention(c) (DeviceRef?, ContactCallback?) -> Void
    private typealias Start = @convention(c) (DeviceRef?, Int32) -> Void
    private typealias Stop = @convention(c) (DeviceRef?) -> Void
    private typealias Release = @convention(c) (DeviceRef?) -> Void

    private struct Symbols {
        let createDefault: CreateDefault
        let register: Register
        let unregister: Register
        let start: Start
        let stop: Stop
        let release: Release?
    }

    private static let frameworkPath =
        "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport"

    private static let symbols: Symbols? = {
        guard let framework = dlopen(frameworkPath, RTLD_LAZY | RTLD_LOCAL) else { return nil }
        func resolve<T>(_ name: String, as type: T.Type) -> T? {
            dlsym(framework, name).map { unsafeBitCast($0, to: type) }
        }
        guard let createDefault = resolve("MTDeviceCreateDefault", as: CreateDefault.self),
            let register = resolve("MTRegisterContactFrameCallback", as: Register.self),
            let unregister = resolve("MTUnregisterContactFrameCallback", as: Register.self),
            let start = resolve("MTDeviceStart", as: Start.self),
            let stop = resolve("MTDeviceStop", as: Stop.self)
        else { return nil }
        return Symbols(
            createDefault: createDefault, register: register, unregister: unregister,
            start: start, stop: stop, release: resolve("MTDeviceRelease", as: Release.self))
    }()

    /// 콜백이 부를 처리기. 콜백은 다른 스레드라 잠금으로 지킨다.
    private static let handlerLock = NSLock()
    private static var currentHandler: FrameHandler?

    private static let contactCallback: ContactCallback = { _, contacts, count, timestamp, _ in
        var touches: [TrackpadTouch] = []
        if let contacts, count > 0 {
            let buffer = UnsafeRawBufferPointer(
                start: contacts, count: Int(count) * TrackpadContactLayout.stride)
            // 배치가 어긋난 프레임은 넘기지 않는다(모두 뗀 것과 다르다).
            guard let parsed = TrackpadContactLayout.touches(in: buffer, count: Int(count)) else {
                return 0
            }
            touches = parsed
        }
        MultitouchSource.handlerLock.lock()
        let handler = MultitouchSource.currentHandler
        MultitouchSource.handlerLock.unlock()
        handler?(TrackpadFrame(timestamp: timestamp, touches: touches))
        return 0
    }

    // MARK: State

    private var device: DeviceRef?

    /// 이 Mac에서 내장 트랙패드를 읽을 수 있는지.
    static var isAvailable: Bool { symbols != nil }

    var isRunning: Bool { device != nil }

    /// 트랙패드를 읽기 시작한다. 이미 읽는 중이면 처리기만 바꾼다.
    /// - Returns: 시작했으면 true. 비공개 프레임워크나 장치가 없으면 false.
    @discardableResult
    func start(handler: @escaping FrameHandler) -> Bool {
        Self.handlerLock.lock()
        Self.currentHandler = handler
        Self.handlerLock.unlock()
        guard device == nil else { return true }
        guard let symbols = Self.symbols, let created = symbols.createDefault() else {
            return false
        }
        symbols.register(created, Self.contactCallback)
        symbols.start(created, 0)
        device = created
        return true
    }

    func stop() {
        if let device, let symbols = Self.symbols {
            symbols.unregister(device, Self.contactCallback)
            symbols.stop(device)
            symbols.release?(device)
        }
        device = nil
        Self.handlerLock.lock()
        Self.currentHandler = nil
        Self.handlerLock.unlock()
    }

    deinit { stop() }
}

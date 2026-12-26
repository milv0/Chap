import Foundation
import IOKit.ps

/// 전원 연결·분리를 지켜본다. 공개 IOKit 전원 정보(`IOPSNotificationCreateRunLoopSource`)라 권한이
/// 필요 없고, 폴링하지 않는다: 전원 상태가 바뀔 때만 시스템이 메인 런루프에서 부른다.
/// 콜백에 넘길 문맥이 C 포인터라 처리기는 한 번에 하나만 둔다(앱에 하나뿐이다).
final class PowerSourceWatcher {
    typealias Handler = (_ previous: PowerState?, _ current: PowerState) -> Void

    private static var handler: Handler?
    private static var lastState: PowerState?
    private var source: CFRunLoopSource?

    /// 지금 전원 상태. 읽지 못하면 nil.
    static func currentState() -> PowerState? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
            let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef]
        else { return nil }
        let providing = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String?
        let isPluggedIn = providing == kIOPSACPowerValue
        // 내장 배터리를 찾는다. 없으면(데스크톱) %도 없다.
        for item in list {
            guard
                let description = IOPSGetPowerSourceDescription(info, item)?
                    .takeUnretainedValue() as? [String: Any],
                description[kIOPSTypeKey] as? String == kIOPSInternalBatteryType
            else { continue }
            let current = description[kIOPSCurrentCapacityKey] as? Int
            let maximum = description[kIOPSMaxCapacityKey] as? Int
            let percent = current.flatMap { current in
                maximum.map { $0 > 0 ? Int((Double(current) / Double($0) * 100).rounded()) : 0 }
            }
            let isCharging = description[kIOPSIsChargingKey] as? Bool ?? false
            return PowerState(isPluggedIn: isPluggedIn, isCharging: isCharging, percent: percent)
        }
        return PowerState(isPluggedIn: isPluggedIn, isCharging: false, percent: nil)
    }

    /// 지켜보기 시작한다. 메인 스레드에서 부른다.
    func start(handler: @escaping Handler) {
        precondition(Thread.isMainThread)
        Self.handler = handler
        Self.lastState = Self.currentState()
        guard source == nil,
            let created = IOPSNotificationCreateRunLoopSource(
                { _ in
                    guard let state = PowerSourceWatcher.currentState() else { return }
                    let previous = PowerSourceWatcher.lastState
                    PowerSourceWatcher.lastState = state
                    PowerSourceWatcher.handler?(previous, state)
                }, nil)?.takeRetainedValue()
        else { return }
        CFRunLoopAddSource(CFRunLoopGetMain(), created, .defaultMode)
        source = created
    }

    func stop() {
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .defaultMode) }
        source = nil
        Self.handler = nil
    }

    deinit { stop() }
}

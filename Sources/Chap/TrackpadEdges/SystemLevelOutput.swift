import AudioToolbox
import CoreAudio
import CoreGraphics
import Foundation

/// 가장자리가 바꾸는 값(음량·밝기)을 읽고 쓴다. 값은 0~1.
/// `read`는 조절을 시작할 때 한 번 부르고, 그때 찾은 장치·화면을 그 조절이 끝날 때까지 쓴다
/// (트랙패드 프레임마다 장치 목록을 다시 찾지 않는다). `trackpad-edges` 큐에서만 부른다.
protocol SystemLevelOutput: AnyObject {
    func read() -> Double?
    func write(_ value: Double)
}

// MARK: - Volume

/// 기본 출력 장치의 음량. 공개 API(CoreAudio)만 쓰고 권한이 필요 없다.
/// 기본 출력 장치는 조절을 시작할 때마다 새로 찾는다(이어폰을 꽂으면 바뀐다).
final class VolumeOutput: SystemLevelOutput {
    private var device: AudioDeviceID?
    /// 마지막으로 쓴(또는 시작할 때 읽은) 값. 0을 지날 때만 음소거를 바꾼다.
    private var lastValue: Double?

    func read() -> Double? {
        device = Self.defaultOutputDevice()
        lastValue = nil
        guard let device else { return nil }
        var volume = Float32(0)
        var size = UInt32(MemoryLayout<Float32>.size)
        var address = Self.address(kAudioHardwareServiceDeviceProperty_VirtualMainVolume)
        guard AudioObjectHasProperty(device, &address),
            AudioObjectGetPropertyData(device, &address, 0, nil, &size, &volume) == noErr
        else { return nil }
        lastValue = Double(volume)
        return Double(volume)
    }

    func write(_ value: Double) {
        guard let device = device ?? Self.defaultOutputDevice() else { return }
        let clamped = TrackpadEdgeLevel.clamped(value)
        var volume = Float32(clamped)
        var address = Self.address(kAudioHardwareServiceDeviceProperty_VirtualMainVolume)
        guard Self.isSettable(device, &address) else { return }
        AudioObjectSetPropertyData(
            device, &address, 0, nil, UInt32(MemoryLayout<Float32>.size), &volume)
        // 0으로 내리면 음소거, 다시 올리면 음소거를 푼다(키보드 음량 키와 같다). 0을 지날 때만 바꾼다.
        let wasSilent = lastValue.map { $0 == 0 }
        lastValue = clamped
        guard wasSilent != (clamped == 0) else { return }
        var mute = UInt32(clamped == 0 ? 1 : 0)
        var muteAddress = Self.address(kAudioDevicePropertyMute)
        if Self.isSettable(device, &muteAddress) {
            AudioObjectSetPropertyData(
                device, &muteAddress, 0, nil, UInt32(MemoryLayout<UInt32>.size), &mute)
        }
    }

    private static func defaultOutputDevice() -> AudioDeviceID? {
        var device = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        guard
            AudioObjectGetPropertyData(
                AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device)
                == noErr, device != kAudioObjectUnknown
        else { return nil }
        return device
    }

    private static func address(_ selector: AudioObjectPropertySelector)
        -> AudioObjectPropertyAddress
    {
        AudioObjectPropertyAddress(
            mSelector: selector, mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain)
    }

    private static func isSettable(
        _ device: AudioDeviceID, _ address: inout AudioObjectPropertyAddress
    ) -> Bool {
        var settable = DarwinBoolean(false)
        return AudioObjectHasProperty(device, &address)
            && AudioObjectIsPropertySettable(device, &address, &settable) == noErr
            && settable.boolValue
    }
}

// MARK: - Brightness

/// 내장 화면 밝기. 공개 API가 없어 비공개 DisplayServices를 실행 중에만 불러온다.
/// 없거나 내장 화면이 없으면(외장 모니터만 쓰는 Mac) 읽기가 nil이고 쓰기는 아무것도 하지 않는다.
final class BrightnessOutput: SystemLevelOutput {
    private typealias GetBrightness =
        @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    private typealias SetBrightness = @convention(c) (CGDirectDisplayID, Float) -> Int32

    private static let functions: (get: GetBrightness, set: SetBrightness)? = {
        let path = "/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices"
        guard let framework = dlopen(path, RTLD_LAZY | RTLD_LOCAL),
            let get = dlsym(framework, "DisplayServicesGetBrightness"),
            let set = dlsym(framework, "DisplayServicesSetBrightness")
        else { return nil }
        return (
            unsafeBitCast(get, to: GetBrightness.self), unsafeBitCast(set, to: SetBrightness.self)
        )
    }()

    /// 이 Mac에서 내장 화면 밝기를 바꿀 수 있는지.
    static var isAvailable: Bool { functions != nil && builtInDisplay() != nil }

    /// 조절을 시작할 때 찾은 내장 화면.
    private var display: CGDirectDisplayID?

    func read() -> Double? {
        display = Self.builtInDisplay()
        guard let functions = Self.functions, let display else { return nil }
        var brightness = Float(0)
        guard functions.get(display, &brightness) == 0 else { return nil }
        return Double(brightness)
    }

    func write(_ value: Double) {
        guard let functions = Self.functions, let display = display ?? Self.builtInDisplay() else {
            return
        }
        _ = functions.set(display, Float(TrackpadEdgeLevel.clamped(value)))
    }

    private static func builtInDisplay() -> CGDirectDisplayID? {
        var count = UInt32(0)
        guard CGGetOnlineDisplayList(0, nil, &count) == .success, count > 0 else { return nil }
        var displays = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetOnlineDisplayList(count, &displays, &count) == .success else { return nil }
        return displays.prefix(Int(count)).first { CGDisplayIsBuiltin($0) != 0 }
    }
}

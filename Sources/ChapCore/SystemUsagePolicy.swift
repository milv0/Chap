import Foundation

/// 노치 System 칸의 CPU·메모리 사용률 계산(순수 로직). 측정값은 앱 쪽 `SystemUsageSampler`가
/// 공개 Mach API(`host_statistics`, `host_statistics64`)로 읽어 넘긴다.
/// 계산 방식은 RunCat을 만든 Kyome22의 SystemInfoKit(Apache 2.0)과 같은 공식을 따른다.
public enum SystemUsagePolicy {
    /// 도커가 열려 있는 동안 다시 재는 간격(초).
    public static let interval: TimeInterval = 2
    /// 처음 열 때 CPU 기준값을 잡고 첫 사용률을 보여 주기까지 기다리는 시간(초).
    public static let firstSampleDelay: TimeInterval = 0.6
    /// 이 비율을 넘으면 막대를 경고색으로 그린다.
    public static let highUsage: Double = 0.85

    /// 모든 코어를 합친 누적 CPU 틱(`host_cpu_load_info`).
    public struct CPUTicks: Equatable, Sendable {
        public var user: UInt32
        public var system: UInt32
        public var idle: UInt32
        public var nice: UInt32

        public init(user: UInt32, system: UInt32, idle: UInt32, nice: UInt32) {
            self.user = user
            self.system = system
            self.idle = idle
            self.nice = nice
        }
    }

    /// 두 측정 사이의 CPU 사용률(0…1). (user + system + nice) / 전체.
    /// 틱은 32비트 누적값이라 넘쳐서 0으로 돌아갈 수 있어 뺄셈은 넘침을 허용한다. 지난 틱이 없으면 nil.
    public static func cpuUsage(from previous: CPUTicks, to current: CPUTicks) -> Double? {
        let user = Double(current.user &- previous.user)
        let system = Double(current.system &- previous.system)
        let idle = Double(current.idle &- previous.idle)
        let nice = Double(current.nice &- previous.nice)
        let total = user + system + idle + nice
        guard total > 0 else { return nil }
        return min(max((user + system + nice) / total, 0), 1)
    }

    /// 메모리 페이지 수(`vm_statistics64`).
    public struct MemoryPages: Equatable, Sendable {
        public var active: UInt64
        public var inactive: UInt64
        public var speculative: UInt64
        public var wired: UInt64
        public var compressed: UInt64
        public var purgeable: UInt64
        public var external: UInt64

        public init(
            active: UInt64, inactive: UInt64, speculative: UInt64, wired: UInt64,
            compressed: UInt64, purgeable: UInt64, external: UInt64
        ) {
            self.active = active
            self.inactive = inactive
            self.speculative = speculative
            self.wired = wired
            self.compressed = compressed
            self.purgeable = purgeable
            self.external = external
        }
    }

    /// 쓰고 있는 메모리(바이트). 활성 상태 보기의 "사용된 메모리"처럼 앱 메모리 + wired + 압축이다.
    /// 앱 메모리 = active + inactive + speculative − (purgeable + external, 언제든 비울 수 있는 캐시).
    public static func usedMemoryBytes(_ pages: MemoryPages, pageSize: UInt64) -> UInt64 {
        let cached = pages.purgeable + pages.external
        let resident = pages.active + pages.inactive + pages.speculative
        let app = resident > cached ? resident - cached : 0
        return (app + pages.wired + pages.compressed) * pageSize
    }

    /// 전체 메모리 대비 쓰는 비율(0…1).
    public static func memoryUsage(usedBytes: UInt64, totalBytes: UInt64) -> Double {
        guard totalBytes > 0 else { return 0 }
        return min(Double(usedBytes) / Double(totalBytes), 1)
    }

    /// "23%". 값이 아직 없으면 "–".
    public static func percentLabel(_ fraction: Double?) -> String {
        guard let fraction else { return "–" }
        return "\(Int((min(max(fraction, 0), 1) * 100).rounded()))%"
    }

    /// "9.8 of 16 GB". 쓰는 양은 소수 한 자리, 전체는 정수 GB(16·24·36 GB처럼 판매 용량 그대로).
    public static func memoryDetailLabel(usedBytes: UInt64, totalBytes: UInt64) -> String {
        let gigabyte = 1_073_741_824.0
        let used = Double(usedBytes) / gigabyte
        let total = (Double(totalBytes) / gigabyte).rounded()
        return String(
            format: "%.1f of %.0f GB", locale: Locale(identifier: "en_US_POSIX"), used, total)
    }

    // MARK: Storage

    /// 저장 공간은 자주 바뀌지 않고 읽는 데 메모리보다 오래 걸려 이 간격(초)마다만 잰다.
    public static let storageInterval: TimeInterval = 30

    /// 시동 디스크를 쓰는 비율(0…1). 남은 공간은 "중요한 용도에 쓸 수 있는 공간"(지울 수 있는 캐시 포함)이라
    /// Finder·시스템 설정의 사용 가능 공간과 같다.
    public static func storageUsage(availableBytes: UInt64, totalBytes: UInt64) -> Double {
        guard totalBytes > 0 else { return 0 }
        let used = totalBytes > availableBytes ? totalBytes - availableBytes : 0
        return min(Double(used) / Double(totalBytes), 1)
    }

    /// "312 GB free". Finder처럼 1000 단위로 센다. 100 GB 아래는 소수 한 자리, 1000 GB 넘으면 TB.
    public static func storageDetailLabel(availableBytes: UInt64) -> String {
        let posix = Locale(identifier: "en_US_POSIX")
        let gigabytes = Double(availableBytes) / 1_000_000_000
        if gigabytes >= 1000 {
            return String(format: "%.1f TB free", locale: posix, gigabytes / 1000)
        }
        let format = gigabytes < 100 ? "%.1f GB free" : "%.0f GB free"
        return String(format: format, locale: posix, gigabytes)
    }
}

/// 메뉴 막대 물범이 CPU·메모리에 따라 꼬리를 흔드는 빠르기(RunCat처럼). 사용량을 몇 단계로 묶어
/// 측정마다 흔드는 박자가 조금씩 바뀌며 떨리지 않게 한다.
public enum StatusSealPolicy {
    /// CPU가 이보다 한가하면 쉰다(꼬리를 내린 채). 메모리가 거의 찼으면 쉬지 않는다.
    public static let restBelow: Double = 0.10

    /// 사용량 상한(이 값 미만)과 한 프레임(꼬리 들기 또는 내리기) 길이(초). 흔들기 한 번은 두 프레임이다.
    /// 메뉴 막대 단추를 다시 그릴 때마다 Chap CPU가 든다(2.27 측정: 0.5초 약 1.0%, 0.16초 약 2.7%, 0.1초 약 3.9%).
    /// 한가할 때는 느리게(0.5초), 바쁠수록 크게 빨라져 75% 넘으면 0.1초(초당 10번)다.
    /// 가장 빠른 단계는 Mac이 이미 아주 바쁠 때만 쓰인다.
    public static let steps: [(below: Double, frame: Double)] = [
        (0.25, 0.5), (0.50, 0.28), (0.75, 0.16), (.infinity, 0.1),
    ]

    /// 메모리가 이만큼 차면 CPU가 한가해도 바쁜 단계(50~75%)로 흔든다. 막대가 주황이 되는 선과 같다.
    public static let memoryBusy: Double = SystemUsagePolicy.highUsage
    /// 메모리가 이만큼 차면 가장 빠른 단계로 흔든다.
    public static let memoryFull: Double = 0.95

    /// 박자를 정할 사용량: CPU, 그리고 메모리가 거의 찼으면 그만큼 끌어올린 값 중 큰 쪽.
    /// macOS는 한가해도 메모리를 60~80% 쓰므로 그 아래 메모리는 셈에 넣지 않는다.
    public static func load(cpu: Double?, memory: Double?) -> Double? {
        let memoryLoad: Double? =
            switch memory {
            case let memory? where memory >= memoryFull: 1
            case let memory? where memory >= memoryBusy: 0.5
            default: nil
            }
        switch (cpu, memoryLoad) {
        case (let cpu?, let memoryLoad?): return max(cpu, memoryLoad)
        case (let cpu?, nil): return cpu
        case (nil, let memoryLoad?): return memoryLoad
        case (nil, nil): return nil
        }
    }

    /// CPU(·메모리) 사용률(0…1)에 맞는 프레임 길이. 쉴 때는 nil.
    public static func frameDuration(cpu: Double?, memory: Double? = nil) -> Double? {
        guard let load = load(cpu: cpu, memory: memory), load >= restBelow else { return nil }
        return steps.first { load < $0.below }?.frame
    }
}

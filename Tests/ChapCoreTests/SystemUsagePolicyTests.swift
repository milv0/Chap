import Foundation
import Testing

@testable import Chap

@Suite("System usage")
struct SystemUsagePolicyTests {
    private typealias Ticks = SystemUsagePolicy.CPUTicks

    @Test("CPU usage is busy ticks over all ticks between two samples")
    func cpuUsage() throws {
        let before = Ticks(user: 100, system: 50, idle: 800, nice: 0)
        let after = Ticks(user: 160, system: 70, idle: 900, nice: 20)
        // 바쁨 60 + 20 + 20 = 100, 전체 200.
        let usage = try #require(SystemUsagePolicy.cpuUsage(from: before, to: after))
        #expect(abs(usage - 0.5) < 0.000_1)
    }

    @Test("no ticks in between means no reading yet")
    func cpuNoTicks() {
        let same = Ticks(user: 5, system: 5, idle: 5, nice: 0)
        #expect(SystemUsagePolicy.cpuUsage(from: same, to: same) == nil)
    }

    @Test("a 32-bit tick counter that wraps around still gives a sensible reading")
    func cpuWrapAround() throws {
        let before = Ticks(user: UInt32.max - 9, system: 0, idle: 0, nice: 0)
        let after = Ticks(user: 10, system: 0, idle: 20, nice: 0)
        // user는 넘쳐서 20 증가, idle 20 증가.
        let usage = try #require(SystemUsagePolicy.cpuUsage(from: before, to: after))
        #expect(abs(usage - 0.5) < 0.000_1)
    }

    @Test("used memory is app memory plus wired and compressed, minus purgeable cache")
    func usedMemory() {
        let pages = SystemUsagePolicy.MemoryPages(
            active: 1000, inactive: 500, speculative: 100, wired: 300, compressed: 200,
            purgeable: 50, external: 150)
        // 앱 = 1600 − 200 = 1400, 더하기 wired 300 + 압축 200 = 1900 페이지.
        #expect(SystemUsagePolicy.usedMemoryBytes(pages, pageSize: 16_384) == 1900 * 16_384)
        let cacheOnly = SystemUsagePolicy.MemoryPages(
            active: 10, inactive: 0, speculative: 0, wired: 0, compressed: 0, purgeable: 20,
            external: 0)
        #expect(SystemUsagePolicy.usedMemoryBytes(cacheOnly, pageSize: 4096) == 0)
    }

    @Test("labels read plainly")
    func labels() {
        let gigabyte: UInt64 = 1_073_741_824
        #expect(SystemUsagePolicy.percentLabel(nil) == "–")
        #expect(SystemUsagePolicy.percentLabel(0.234) == "23%")
        #expect(SystemUsagePolicy.percentLabel(1.2) == "100%")
        #expect(
            SystemUsagePolicy.memoryDetailLabel(
                usedBytes: gigabyte * 98 / 10, totalBytes: 16 * gigabyte) == "9.8 of 16 GB")
        #expect(
            SystemUsagePolicy.memoryUsage(usedBytes: 8 * gigabyte, totalBytes: 16 * gigabyte)
                == 0.5)
        #expect(SystemUsagePolicy.memoryUsage(usedBytes: 1, totalBytes: 0) == 0)
    }
}

@Suite("Menu bar seal follows CPU")
struct StatusSealPolicyTests {
    @Test("the seal rests when the Mac is quiet and wags faster as CPU climbs")
    func frameDurations() throws {
        #expect(StatusSealPolicy.frameDuration(cpu: nil) == nil)
        #expect(StatusSealPolicy.frameDuration(cpu: 0.05) == nil)
        #expect(StatusSealPolicy.frameDuration(cpu: 0.10) == 0.5)
        #expect(StatusSealPolicy.frameDuration(cpu: 0.30) == 0.28)
        #expect(StatusSealPolicy.frameDuration(cpu: 0.60) == 0.16)
        let busiest = try #require(StatusSealPolicy.frameDuration(cpu: 1.0))
        #expect(busiest == 0.1)
        // 가장 바빠도 1초에 10번 넘게 다시 그리지 않는다(메뉴 막대 다시 그리기 비용 상한, 측정).
        #expect(1 / busiest <= 10)
        // 한가할 때와 가장 바쁠 때 빠르기 차이가 다섯 배다.
        let calmest = try #require(StatusSealPolicy.frameDuration(cpu: 0.10))
        #expect(calmest / busiest >= 5)
        // 단계가 올라갈수록 빨라진다.
        let frames = StatusSealPolicy.steps.map(\.frame)
        #expect(frames == frames.sorted(by: >))
    }

    @Test("nearly full memory speeds the seal up even when CPU is quiet")
    func memoryPressure() {
        // 평소 메모리(60~80%)는 박자를 바꾸지 않는다.
        #expect(StatusSealPolicy.frameDuration(cpu: 0.05, memory: 0.75) == nil)
        #expect(StatusSealPolicy.frameDuration(cpu: 0.30, memory: 0.80) == 0.28)
        // 85% 넘으면 바쁜 단계, 95% 넘으면 가장 빠른 단계.
        #expect(StatusSealPolicy.frameDuration(cpu: 0.05, memory: 0.86) == 0.16)
        #expect(StatusSealPolicy.frameDuration(cpu: nil, memory: 0.97) == 0.1)
        // CPU가 더 바쁘면 CPU를 따른다.
        #expect(StatusSealPolicy.frameDuration(cpu: 0.9, memory: 0.86) == 0.1)
    }

    @Test("the setting is off for older configs and round-trips")
    func setting() throws {
        let missing = try JSONDecoder().decode(Config.self, from: Data(#"{"sites": []}"#.utf8))
        #expect(!missing.statusBarSealCPU)
        let on = Config(statusBarSealCPU: true, sites: [])
        let decoded = try JSONDecoder().decode(Config.self, from: JSONEncoder().encode(on))
        #expect(decoded.statusBarSealCPU)
        let vm = SettingsViewModel(config: Config(sites: []))
        vm.statusBarSealCPU = true
        #expect(vm.hasChanges)
        #expect(vm.globalsConfig.statusBarSealCPU)
    }

    @Test("the tail-up outline differs only at the tail and keeps the same face")
    func tailUpOutline() {
        let rest = Set(ChapMascot.menuBarOutline(for: .rest).map { [$0.x, $0.y] })
        let up = Set(ChapMascot.menuBarOutline(for: .tailUp).map { [$0.x, $0.y] })
        #expect(rest != up)
        #expect(rest.symmetricDifference(up).allSatisfy { $0[0] >= 19 })
        // 꼬리 끝은 쉬는 꼬리 끝보다 두 칸 위다(노치 물범과 같은 꼬리).
        let restTip = rest.filter { $0[0] >= 19 }.map { $0[1] }.min() ?? 0
        let upTip = up.filter { $0[0] >= 19 }.map { $0[1] }.min() ?? 0
        #expect(restTip - upTip == 2)
        #expect(ChapMascot.menuBarFace.isSubset(of: up))
        #expect(Set(ChapMascot.menuBarOutline.map { [$0.x, $0.y] }) == rest)
    }
}

@Suite("Storage usage")
struct StorageUsagePolicyTests {
    @Test("storage usage is the used share of the startup disk")
    func usageIsUsedShare() {
        let usage = SystemUsagePolicy.storageUsage(
            availableBytes: 125_000_000_000, totalBytes: 500_000_000_000)

        #expect(usage == 0.75)
    }

    @Test("more free space than the disk size reads as empty, and a zero-size disk as zero")
    func oddSizesStayInRange() {
        #expect(SystemUsagePolicy.storageUsage(availableBytes: 600, totalBytes: 500) == 0)
        #expect(SystemUsagePolicy.storageUsage(availableBytes: 0, totalBytes: 0) == 0)
    }

    @Test(
        "free space reads like Finder, in 1000s",
        arguments: [
            (UInt64(312_400_000_000), "312 GB free"),
            (UInt64(31_040_000_000), "31.0 GB free"),
            (UInt64(1_260_000_000_000), "1.3 TB free"),
            (UInt64(0), "0.0 GB free"),
        ])
    func freeSpaceLabel(bytes: UInt64, label: String) {
        #expect(SystemUsagePolicy.storageDetailLabel(availableBytes: bytes) == label)
    }
}

import Darwin
import SwiftUI

// MARK: - Sampler

/// CPU·메모리를 공개 Mach API로 읽는다. 권한이 필요 없고, 한 번 읽는 데 수 마이크로초라 메인 스레드에서 읽는다.
enum SystemUsageSampler {
    /// 모든 코어를 합친 누적 CPU 틱. 읽지 못하면 nil.
    static func cpuTicks() -> SystemUsagePolicy.CPUTicks? {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(
            MemoryLayout<host_cpu_load_info_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        return SystemUsagePolicy.CPUTicks(
            user: info.cpu_ticks.0, system: info.cpu_ticks.1, idle: info.cpu_ticks.2,
            nice: info.cpu_ticks.3)
    }

    /// 쓰고 있는 메모리(바이트). 읽지 못하면 nil.
    static func usedMemoryBytes() -> UInt64? {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        var pageSize: vm_size_t = 0
        guard host_page_size(mach_host_self(), &pageSize) == KERN_SUCCESS else { return nil }
        let pages = SystemUsagePolicy.MemoryPages(
            active: UInt64(stats.active_count), inactive: UInt64(stats.inactive_count),
            speculative: UInt64(stats.speculative_count), wired: UInt64(stats.wire_count),
            compressed: UInt64(stats.compressor_page_count),
            purgeable: UInt64(stats.purgeable_count), external: UInt64(stats.external_page_count))
        return SystemUsagePolicy.usedMemoryBytes(pages, pageSize: UInt64(pageSize))
    }

    static var totalMemoryBytes: UInt64 { ProcessInfo.processInfo.physicalMemory }
    static var coreCount: Int { ProcessInfo.processInfo.activeProcessorCount }
}

/// 도커가 열려 있는 동안만 2초마다 잰다. 닫히면(뷰가 사라지거나 `willHidePanel`) 멈춰 평소에는 아무 일도 하지 않는다.
/// CPU는 두 측정 사이의 차이라 처음 열 때 0.6초 뒤에 첫 값이 나온다. 메모리는 바로 보인다.
@MainActor
final class SystemUsageModel: ObservableObject {
    @Published private(set) var cpu: Double?
    @Published private(set) var memoryUsed: UInt64?
    let memoryTotal = SystemUsageSampler.totalMemoryBytes

    private var previousTicks: SystemUsagePolicy.CPUTicks?
    private var timer: Timer?

    var memory: Double? {
        memoryUsed.map { SystemUsagePolicy.memoryUsage(usedBytes: $0, totalBytes: memoryTotal) }
    }

    func start() {
        guard timer == nil else { return }
        previousTicks = SystemUsageSampler.cpuTicks()
        memoryUsed = SystemUsageSampler.usedMemoryBytes()
        let first = Timer(timeInterval: SystemUsagePolicy.firstSampleDelay, repeats: false) {
            [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.timer != nil else { return }
                self.sample()
                self.scheduleRepeating()
            }
        }
        RunLoop.main.add(first, forMode: .common)
        timer = first
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        previousTicks = nil
    }

    private func scheduleRepeating() {
        let repeating = Timer(timeInterval: SystemUsagePolicy.interval, repeats: true) {
            [weak self] _ in
            MainActor.assumeIsolated { self?.sample() }
        }
        // 정확한 순간이 중요하지 않으니 시스템이 다른 타이머와 묶어 깨우게 둔다.
        repeating.tolerance = 0.5
        RunLoop.main.add(repeating, forMode: .common)
        timer = repeating
    }

    private func sample() {
        if let ticks = SystemUsageSampler.cpuTicks() {
            if let previousTicks,
                let usage = SystemUsagePolicy.cpuUsage(from: previousTicks, to: ticks)
            {
                cpu = usage
            }
            previousTicks = ticks
        }
        if let used = SystemUsageSampler.usedMemoryBytes() { memoryUsed = used }
    }
}

/// 사용률 막대. 높아지면(85% 넘게) 주황으로 바꿔 한눈에 띄게 한다.
private struct SystemUsageBar: View {
    let value: Double
    let palette: NotchWidgetPalette
    var thickness: CGFloat = 3

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(palette.subtleSurface)
                Capsule()
                    .fill(value > SystemUsagePolicy.highUsage ? Color.orange : palette.accent)
                    .frame(width: max(geo.size.width * value, value > 0 ? 4 : 0))
            }
        }
        .frame(height: thickness)
        .animation(.easeOut(duration: 0.3), value: value)
    }
}

// MARK: - Bottom line

/// 도커 맨 아래 얇은 한 줄: CPU·메모리를 `CPU 23% ▬  Memory 61% ▬  11 cores · 9.8 of 16 GB`로 보여 준다.
/// 도커가 열려 있는 동안만 2초마다 잰다. 권한 없음, 기록 없음.
struct NotchSystemBar: View {
    let palette: NotchWidgetPalette

    /// 렌더 도구만 쓰는 고정 값(CPU 비율, 쓰는 바이트, 전체 바이트). 실제 앱에서는 nil이다.
    static var previewSample: (cpu: Double, used: UInt64, total: UInt64)?

    /// 줄 높이(구분선 아래). 10pt 글자 한 줄만 담아 칸 아래 주석처럼 읽힌다.
    static let lineHeight: CGFloat = 12
    /// 구분선과 줄 사이, 줄과 도커 아래 끝 사이 간격. 같은 값이라 줄이 두 선 사이 가운데에 온다.
    /// 도커는 이 줄이 있을 때 아래 여백을 이 값으로 줄인다(`NotchLauncherPanelView.contentBody`).
    static let inset: CGFloat = 6
    /// 막대 하나의 폭. 퍼센트 숫자와 함께 한눈에 읽히는 최소 길이.
    static let meterWidth: CGFloat = 64

    @StateObject private var model = SystemUsageModel()

    private var cpu: Double? { Self.previewSample?.cpu ?? model.cpu }
    private var memoryUsed: UInt64? { Self.previewSample?.used ?? model.memoryUsed }
    private var memoryTotal: UInt64 {
        Self.previewSample?.total ?? model.memoryTotal
    }
    private var memory: Double? {
        memoryUsed.map { SystemUsagePolicy.memoryUsage(usedBytes: $0, totalBytes: memoryTotal) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Self.inset) {
            Rectangle()
                .fill(palette.subtleSurface)
                .frame(height: 1)
            HStack(spacing: 14) {
                Image(systemName: "cpu")
                    .font(DS.notchMeta)
                    .foregroundColor(palette.icon)
                    .accessibilityHidden(true)
                meter(title: "CPU", value: cpu)
                meter(title: "Memory", value: memory)
                Spacer(minLength: 8)
                Text(detail)
                    .font(DS.notchMeta)
                    .monospacedDigit()
                    .foregroundColor(palette.secondary)
                    .lineLimit(1)
            }
            .frame(height: Self.lineHeight)
            .padding(.horizontal, 6)
        }
        .onAppear { if Self.previewSample == nil { model.start() } }
        .onDisappear { model.stop() }
        .onReceive(
            NotificationCenter.default.publisher(for: NotchLauncherController.willHidePanel)
        ) { _ in
            model.stop()
        }
    }

    private var detail: String {
        let cores = "\(SystemUsageSampler.coreCount) cores"
        guard let memoryUsed else { return cores }
        return
            "\(cores) · "
            + SystemUsagePolicy.memoryDetailLabel(usedBytes: memoryUsed, totalBytes: memoryTotal)
    }

    private func meter(title: String, value: Double?) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(DS.notchMeta)
                .foregroundColor(palette.secondary)
            Text(SystemUsagePolicy.percentLabel(value))
                .font(DS.notchMeta.weight(.semibold))
                .monospacedDigit()
                .foregroundColor(palette.primary)
            SystemUsageBar(value: value ?? 0, palette: palette)
                .frame(width: Self.meterWidth)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(SystemUsagePolicy.percentLabel(value))
    }
}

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

    /// 시동 디스크의 남은 공간과 전체 용량(바이트). 공개 API, 권한 없음. 메인 스레드 밖에서 부른다.
    static func storage() -> (available: UInt64, total: UInt64)? {
        let keys: Set<URLResourceKey> = [
            .volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey,
        ]
        guard let values = try? URL(fileURLWithPath: "/").resourceValues(forKeys: keys),
            let available = values.volumeAvailableCapacityForImportantUsage,
            let total = values.volumeTotalCapacity, total > 0, available >= 0
        else { return nil }
        return (UInt64(available), UInt64(total))
    }

    static var totalMemoryBytes: UInt64 { ProcessInfo.processInfo.physicalMemory }
    static var coreCount: Int { ProcessInfo.processInfo.activeProcessorCount }
}

/// 도커가 열려 있는 동안만 2초마다 잰다. 닫히면(뷰가 사라지거나 `willHidePanel`) 멈춰 평소에는 아무 일도 하지 않는다.
/// CPU는 두 측정 사이의 차이라 처음 열 때 0.6초 뒤에 첫 값이 나온다. 메모리는 바로 보인다.
/// 저장 공간은 열 때와 30초마다 utility 큐에서 읽는다(볼륨 조회는 Mach 호출보다 느리다).
@MainActor
final class SystemUsageModel: ObservableObject {
    @Published private(set) var cpu: Double?
    @Published private(set) var memoryUsed: UInt64?
    let memoryTotal = SystemUsageSampler.totalMemoryBytes
    @Published private(set) var storage: (available: UInt64, total: UInt64)?

    private static let storageQueue = DispatchQueue(
        label: "com.mingyupark.Chap.storage-usage", qos: .utility)
    private var lastStorageSample: Date?

    private var previousTicks: SystemUsagePolicy.CPUTicks?
    private var timer: Timer?

    var memory: Double? {
        memoryUsed.map { SystemUsagePolicy.memoryUsage(usedBytes: $0, totalBytes: memoryTotal) }
    }

    func start() {
        guard timer == nil else { return }
        previousTicks = SystemUsageSampler.cpuTicks()
        memoryUsed = SystemUsageSampler.usedMemoryBytes()
        sampleStorage()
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
        lastStorageSample = nil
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
        if let lastStorageSample,
            Date().timeIntervalSince(lastStorageSample) < SystemUsagePolicy.storageInterval
        {
            return
        }
        sampleStorage()
    }

    private func sampleStorage() {
        lastStorageSample = Date()
        Self.storageQueue.async { [weak self] in
            let storage = SystemUsageSampler.storage()
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    guard let self, self.timer != nil, let storage else { return }
                    self.storage = storage
                }
            }
        }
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

/// 도커 맨 아래 얇은 한 줄: `CPU 23% ▬  Memory 61% ▬  Storage 72% ▬  9.8 of 16 GB · 312 GB free`.
/// 도커가 열려 있는 동안만 2초마다 잰다. 권한 없음, 기록 없음.
struct NotchSystemBar: View {
    let palette: NotchWidgetPalette

    /// 렌더 도구만 쓰는 고정 값(CPU 비율, 쓰는 바이트, 전체 바이트). 실제 앱에서는 nil이다.
    static var previewSample: (cpu: Double, used: UInt64, total: UInt64)?
    /// 렌더 도구만 쓰는 저장 공간 값(남은 바이트, 전체 바이트).
    static var previewStorage: (available: UInt64, total: UInt64)?

    /// 줄 높이(구분선 아래). 10pt 글자 한 줄만 담아 칸 아래 주석처럼 읽힌다.
    static let lineHeight: CGFloat = 12
    /// 구분선과 줄 사이, 줄과 도커 아래 끝 사이 간격. 같은 값이라 줄이 두 선 사이 가운데에 온다.
    /// 도커는 이 줄이 있을 때 아래 여백을 이 값으로 줄인다(`NotchLauncherPanelView.contentBody`).
    static let inset: CGFloat = 6
    /// 막대 하나의 폭. 퍼센트 숫자와 함께 한눈에 읽히는 최소 길이. 도커가 좁으면 짧은 막대로 줄인다.
    static let meterWidth: CGFloat = 56
    static let compactMeterWidth: CGFloat = 32

    @StateObject private var model = SystemUsageModel()

    private var cpu: Double? { Self.previewSample?.cpu ?? model.cpu }
    private var memoryUsed: UInt64? { Self.previewSample?.used ?? model.memoryUsed }
    private var memoryTotal: UInt64 {
        Self.previewSample?.total ?? model.memoryTotal
    }
    private var memory: Double? {
        memoryUsed.map { SystemUsagePolicy.memoryUsage(usedBytes: $0, totalBytes: memoryTotal) }
    }
    private var storageValues: (available: UInt64, total: UInt64)? {
        Self.previewStorage ?? model.storage
    }
    private var storage: Double? {
        storageValues.map {
            SystemUsagePolicy.storageUsage(availableBytes: $0.available, totalBytes: $0.total)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Self.inset) {
            Rectangle()
                .fill(palette.subtleSurface)
                .frame(height: 1)
            // 도커 폭이 칸 수에 따라 바뀌므로 들어가는 가장 긴 모양을 고른다:
            // 막대 셋 + 메모리·남은 공간 글자 → 막대 셋 → 짧은 막대 셋 → 숫자만.
            ViewThatFits(in: .horizontal) {
                line(meterWidth: Self.meterWidth, showsDetail: true)
                line(meterWidth: Self.meterWidth, showsDetail: false)
                line(meterWidth: Self.compactMeterWidth, showsDetail: false)
                percentsOnly
            }
            // 이 줄은 도커 폭을 정하지 않는다(칸 수에 맞춰 좁아지는 도커를 넓히지 않게). 이상 폭을 0으로 알리고
            // 주어진 폭 안에서 위 네 모양 중 들어가는 것을 고른다.
            .frame(minWidth: 0, idealWidth: 0, maxWidth: .infinity, alignment: .leading)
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

    private func line(meterWidth: CGFloat, showsDetail: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "cpu")
                .font(DS.notchMeta)
                .foregroundColor(palette.icon)
                .accessibilityHidden(true)
            activityMonitorLink { meter(title: "CPU", value: cpu, width: meterWidth) }
            activityMonitorLink { meter(title: "Memory", value: memory, width: meterWidth) }
            storageLink { meter(title: "Storage", value: storage, width: meterWidth) }
            Spacer(minLength: 8)
            if showsDetail, !detail.isEmpty {
                Text(detail)
                    .font(DS.notchMeta)
                    .monospacedDigit()
                    .foregroundColor(palette.secondary)
                    .lineLimit(1)
                    .fixedSize()
            }
        }
    }

    /// 아주 좁은 도커(칸이 없을 때): 막대 없이 숫자만.
    private var percentsOnly: some View {
        HStack(spacing: 10) {
            Image(systemName: "cpu")
                .font(DS.notchMeta)
                .foregroundColor(palette.icon)
                .accessibilityHidden(true)
            ForEach(
                [("CPU", cpu), ("Memory", memory), ("Storage", storage)], id: \.0
            ) { title, value in
                HStack(spacing: 4) {
                    Text(title).foregroundColor(palette.secondary)
                    Text(SystemUsagePolicy.percentLabel(value))
                        .fontWeight(.semibold)
                        .monospacedDigit()
                        .foregroundColor(
                            (value ?? 0) > SystemUsagePolicy.highUsage ? .orange : palette.primary)
                }
                .font(DS.notchMeta)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(title)
                .accessibilityValue(SystemUsagePolicy.percentLabel(value))
                .onTapGesture {
                    if title == "Storage" {
                        Self.openStorageSettings()
                    } else {
                        Self.openActivityMonitor()
                    }
                }
            }
            Spacer(minLength: 0)
        }
    }

    /// "9.8 of 16 GB · 312 GB free". 아직 모르는 값은 뺀다.
    private var detail: String {
        var parts: [String] = []
        if let memoryUsed {
            parts.append(
                SystemUsagePolicy.memoryDetailLabel(usedBytes: memoryUsed, totalBytes: memoryTotal))
        }
        if let storageValues {
            parts.append(
                SystemUsagePolicy.storageDetailLabel(availableBytes: storageValues.available))
        }
        return parts.joined(separator: " · ")
    }

    /// 저장 공간 칸을 누르면 macOS 시스템 설정의 저장 공간을 연다. Chap은 파일을 지우지 않는다:
    /// 정리는 macOS의 저장 공간 관리(권장 사항·큰 파일 검토)에 맡긴다.
    private func storageLink<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        Button(action: Self.openStorageSettings) { content().contentShape(Rectangle()) }
            .buttonStyle(.plain)
            .help("Open Storage settings")
            .accessibilityHint("Opens Storage in System Settings")
    }

    /// CPU·메모리 칸을 누르면 활성 상태 보기를 연다(무엇이 바쁜지 거기서 본다). 앱만 열고 권한은 필요 없다.
    private func activityMonitorLink<Content: View>(@ViewBuilder _ content: () -> Content)
        -> some View
    {
        Button(action: Self.openActivityMonitor) { content().contentShape(Rectangle()) }
            .buttonStyle(.plain)
            .help("Open Activity Monitor")
            .accessibilityHint("Opens Activity Monitor")
    }

    static func openActivityMonitor() {
        guard
            let url = NSWorkspace.shared.urlForApplication(
                withBundleIdentifier: "com.apple.ActivityMonitor")
        else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: .init())
    }

    static func openStorageSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.settings.Storage")
        else { return }
        NSWorkspace.shared.open(url)
    }

    private func meter(title: String, value: Double?, width: CGFloat) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(DS.notchMeta)
                .foregroundColor(palette.secondary)
            Text(SystemUsagePolicy.percentLabel(value))
                .font(DS.notchMeta.weight(.semibold))
                .monospacedDigit()
                .foregroundColor(palette.primary)
            SystemUsageBar(value: value ?? 0, palette: palette)
                .frame(width: width)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(SystemUsagePolicy.percentLabel(value))
    }
}

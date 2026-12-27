import Cocoa
import SwiftUI

/// Notch 탭. 노치 런처 전용 설정을 모아 두어 이후 노치 기능이 늘어나도
/// General이 비대해지지 않는다. 도커 모양(Notch Style)과 Notch Glow는 Appearance 탭에 있다.
struct NotchSettingsView: View {
    @ObservedObject var vm: SettingsViewModel
    let onSave: () -> Void

    /// 실시간 프리뷰용 컨트롤러. 설정 창은 AppDelegate가 소유한 컨트롤러를 빌린다.
    private var notchController: NotchLauncherController? {
        (NSApp.delegate as? AppDelegate)?.notchLauncher
    }

    /// Liquid Glass는 macOS 26(Tahoe)+ 에서만 제공된다.
    static var supportsLiquidGlass: Bool {
        if #available(macOS 26, *) { return true }
        return false
    }

    /// 테스트·렌더는 OS와 무관하게 availability 상태를 고정할 수 있다.
    static func displayedPanelStyle(
        stored: NotchPanelStyle, supportsLiquidGlass: Bool
    ) -> NotchPanelStyle {
        supportsLiquidGlass ? stored : .custom
    }

    private func saveAndPreviewNotchIcons() {
        onSave()
        guard !vm.isApplyingImportedConfig else { return }
        notchController?.previewStripIcons()
    }

    private func slotWidget(_ index: Int) -> NotchWidget {
        vm.notchWidgets.indices.contains(index) ? vm.notchWidgets[index] : .none
    }

    /// 위젯을 슬롯에 배치한다. 같은 위젯이 다른 슬롯에 있으면 자리를 맞바꿔 중복 배치를 막는다
    /// (`NotchSlotsBoard.assigning`).
    @discardableResult
    private func assign(_ widget: NotchWidget, to index: Int) -> Bool {
        guard let next = NotchSlotsBoard.assigning(widget, to: index, in: vm.notchWidgets) else {
            return false
        }
        vm.notchWidgets = next
        return true
    }

    static func widgetName(_ widget: NotchWidget) -> String {
        switch widget {
        case .apps: return "Apps"
        case .screenshots: return "Screenshots"
        case .downloads: return "Downloads"
        case .awake: return "Keep Awake"
        case .todo: return "To-do"
        case .textTools: return "Text Tools"
        case .launchers: return "Launchers"
        case .drop: return "Drop"
        case .none: return "Empty"
        }
    }

    static func widgetSymbol(_ widget: NotchWidget) -> String {
        if let launchType = widget.launchType {
            return LauncherListPolicy.symbolName(for: launchType)
        }
        switch widget {
        case .screenshots: return "camera.viewfinder"
        case .downloads: return "arrow.down.circle"
        case .awake: return "bolt.fill"
        case .todo: return "checklist"
        case .textTools: return "textformat"
        case .launchers: return "square.grid.2x2"
        case .drop: return "tray.and.arrow.down.fill"
        default: return "square.dashed"
        }
    }

    var body: some View {
        SettingsFormPage {
            // 노치 런처는 늘 켜져 있다(2.31). 켜고 끄는 줄은 없다.
            // 컨트롤은 세 가지만 쓴다: 켜고 끄는 건 스위치(또는 여럿이면 체크박스), 하나를 고르는 건
            // 세그먼트, 칸 배치만 칸 타일.
            Group {
                dockSection
                stripSection
                activitySection
                textToolsSection
            }
        }
    }
}

extension NotchSettingsView {
    /// 도커에 무엇이 보이는지: 실제 노치 순서와 같은 6칸 rail, CPU·메모리·저장 공간 한 줄, Screenshots 칸이 읽는 폴더.
    fileprivate var dockSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    ForEach(0..<NotchWidget.slotCount, id: \.self) { index in
                        if index < NotchWidget.shelfSlotCount {
                            let shelf = NotchWidget.shelfSlots[index]
                            ShelfSlotToggle(
                                index: index, shelf: shelf,
                                isOn: slotWidget(index) == shelf
                            ) {
                                vm.notchWidgets[index] =
                                    slotWidget(index) == shelf ? .none : shelf
                            }
                        } else {
                            WidgetSlotBox(
                                index: index,
                                widget: slotWidget(index),
                                onAssign: { assign($0, to: index) },
                                onClear: { _ = assign(.none, to: index) })
                        }
                    }
                }

                // 아직 놓지 않은 위젯만 rail 아래에 둔다. 다 놓았으면 줄 자체가 없다.
                let unplaced = NotchSlotsBoard.unplaced(in: vm.notchWidgets)
                if !unplaced.isEmpty {
                    HStack(spacing: 6) {
                        Text("Add")
                            .font(.caption)
                            .foregroundColor(DS.textSecondary)
                        ForEach(unplaced, id: \.self) { widget in
                            WidgetPaletteChip(widget: widget, isPlaced: false)
                        }
                    }
                }
            }
            .padding(.vertical, 4)
            .onChange(of: vm.notchWidgets) { _, _ in onSave() }

            // 도커 맨 아래 CPU·메모리·저장 공간 한 줄. 칸을 쓰지 않아 켜고 끄기만 한다.
            SettingsToggleRow(
                title: "CPU, Memory & Storage",
                subtitle: "One thin line at the bottom of the dock.",
                help: "CPU and memory every 2 seconds, storage every 30, "
                    + "only while the dock is open. No permission needed; nothing is recorded.",
                isOn: $vm.notchSystemBar
            )
            .onChange(of: vm.notchSystemBar) { _, _ in saveAndPreviewNotchIcons() }

            // 1번 칸 Screenshots 선반이 읽는 폴더.
            ScreenshotFolderRow()
        } header: {
            SettingsSectionHeader(
                title: "Dock", systemImage: "rectangle.split.3x1",
                note: "Click a shelf to turn it off; drag or right-click slots 3–6.")
        }
    }

    /// 노치 양옆으로 잠깐 펼쳐지는 알림. 스크린샷·다운로드는 그 선반이 칸에 놓여 있을 때만 알린다
    /// (놓이지 않은 선반의 폴더는 열지 않는다). 음량·밝기 막대는 Trackpad → Level Bar를 따른다.
    fileprivate var activitySection: some View {
        Section {
            SettingsRow(
                title: "Show",
                subtitle: "Unfolds beside the notch for a moment, then tucks away.",
                help: "Charging: when you plug in or unplug a MacBook. Screenshots and Downloads: "
                    + "when a new file lands in a shelf you placed in Slots. Click a file to see it "
                    + "in Finder. Trackpad volume and brightness also show here."
            ) {
                HStack(spacing: 14) {
                    Toggle("Charging", isOn: $vm.notchActivities.power)
                    Toggle("Screenshots", isOn: $vm.notchActivities.screenshots)
                    Toggle("Downloads", isOn: $vm.notchActivities.downloads)
                }
                .toggleStyle(.checkbox)
                .fixedSize()
            }
            .onChange(of: vm.notchActivities) { _, _ in onSave() }
        } header: {
            SettingsSectionHeader(
                title: "Notch Activity", systemImage: "capsule.on.rectangle",
                note: "Quick news around the notch. No permission needed.")
        }
    }

    /// 검정 띠 오른쪽 도구 아이콘 표시. 바꾸면 새 아이콘 상태의 노치를 잠깐 보여 준다.
    fileprivate var stripSection: some View {
        Section {
            // 아이콘 셋은 서로 독립이라 한 줄 체크박스로 둔다. 기능 설명은 툴팁에 둔다.
            SettingsRow(title: "Show Icons", subtitle: "Changes preview on the notch.") {
                HStack(spacing: 14) {
                    Toggle("Mirror", isOn: $vm.notchMirrorEnabled)
                        .help("A flipped camera preview. Nothing is recorded.")
                    Toggle("Quick Note", isOn: $vm.notchQuickNoteEnabled)
                        .help("Its Option key in Tools works with this off.")
                    Toggle("Cover Screens", isOn: $vm.notchCoverScreensEnabled)
                        .help("Its Option key and message live in Tools.")
                }
                .toggleStyle(.checkbox)
                .fixedSize()
            }
            .onChange(of: vm.notchMirrorEnabled) { _, _ in saveAndPreviewNotchIcons() }
            .onChange(of: vm.notchQuickNoteEnabled) { _, _ in saveAndPreviewNotchIcons() }
            .onChange(of: vm.notchCoverScreensEnabled) { _, _ in saveAndPreviewNotchIcons() }

            if MirrorCamera.access == .denied {
                SettingsRow(
                    title: "Mirror Camera Access",
                    subtitle: "Required only when you open Mirror."
                ) {
                    Button("Camera Access…") {
                        if let url = URL(
                            string:
                                "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera"
                        ) {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    .controlSize(.small)
                }
            }
        } header: {
            SettingsSectionHeader(
                title: "Notch Strip", systemImage: "menubar.rectangle",
                note: "Icons on the black strip, right of the Drop box.")
        }
    }

}

/// 고정 선반 칸. 끌어 옮기거나 다른 위젯을 놓을 수 없고, 누르면 켜고 끈다.
private struct ShelfSlotToggle: View {
    let index: Int
    let shelf: NotchWidget
    let isOn: Bool
    let toggle: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: toggle) {
            VStack(spacing: 5) {
                Image(systemName: NotchSettingsView.widgetSymbol(shelf))
                    .font(.system(size: 16))
                    .frame(height: 20)
                    .foregroundColor(isOn ? DS.accent : DS.textTertiary)
                Text(NotchSettingsView.widgetName(shelf))
                    .font(DS.captionFont)
                    .foregroundColor(isOn ? DS.textPrimary : DS.textTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 3)
            .frame(width: 72, height: 58)
            .background(
                RoundedRectangle(cornerRadius: DS.radiusSmall, style: .continuous)
                    .fill(isOn ? DS.accentSoft : (isHovered ? DS.border.opacity(0.25) : .clear))
            )
            .overlay(
                RoundedRectangle(cornerRadius: DS.radiusSmall, style: .continuous)
                    .strokeBorder(
                        DS.border, style: StrokeStyle(lineWidth: 1, dash: isOn ? [] : [4, 3]))
            )
            .overlay(alignment: .topLeading) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 8))
                    .foregroundColor(DS.textTertiary)
                    .padding(5)
                    .accessibilityHidden(true)
            }
            .overlay(alignment: .topTrailing) {
                // 켜져 있으면 체크, 꺼져 있으면 빈 동그라미. 누르면 바뀐다.
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 11))
                    .foregroundColor(isOn ? DS.accent : DS.textTertiary)
                    .padding(4)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(
            "\(NotchSettingsView.widgetName(shelf)) always sits in slot \(index + 1). "
                + "Click to turn it \(isOn ? "off" : "on")."
        )
        .accessibilityLabel("\(NotchSettingsView.widgetName(shelf)), slot \(index + 1)")
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isToggle)
    }
}

/// 노치 패널의 한 칸을 본뜬 드롭 대상. 위젯을 떨어뜨려 배치하고,
/// 배치된 위젯은 다시 드래그해 다른 칸과 자리를 바꿀 수 있다.
private struct WidgetSlotBox: View {
    let index: Int
    let widget: NotchWidget
    /// 놓을 수 있으면 true. 선반 칸에 다른 위젯, 위젯 칸에 선반을 놓으면 false라 되돌아간다.
    let onAssign: (NotchWidget) -> Bool
    let onClear: () -> Void

    @State private var isHovered = false
    @State private var isDropTargeted = false

    private var isEmpty: Bool { widget == .none }
    private var isShelfSlot: Bool { index < NotchWidget.shelfSlotCount }
    /// 이 칸에 놓을 수 있는 위젯(메뉴·VoiceOver 동작).
    private var choices: [NotchWidget] {
        [
            .launchers, .apps, .screenshots, .downloads, .awake, .todo, .textTools,
        ].filter {
            $0.fits(slot: index)
        }
    }

    var body: some View {
        VStack(spacing: 5) {
            Image(
                systemName: isEmpty && isShelfSlot
                    ? "tray" : NotchSettingsView.widgetSymbol(widget)
            )
            .font(.system(size: 16))
            .frame(height: 20)
            .foregroundColor(isEmpty ? DS.textTertiary : DS.accent)
            Text(
                isEmpty
                    ? (isShelfSlot ? "Off" : "Empty")
                    : NotchSettingsView.widgetName(widget)
            )
            .font(DS.captionFont)
            .foregroundColor(isEmpty ? DS.textTertiary : DS.textPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 3)
        .frame(width: 72, height: 58)
        .background(
            RoundedRectangle(cornerRadius: DS.radiusSmall, style: .continuous)
                .fill(
                    isDropTargeted
                        ? DS.accentSurface
                        : (isEmpty ? Color.clear : DS.accentSoft))
        )
        .overlay(
            RoundedRectangle(cornerRadius: DS.radiusSmall, style: .continuous)
                .strokeBorder(
                    isDropTargeted ? DS.accent : DS.border,
                    style: StrokeStyle(lineWidth: 1, dash: isEmpty ? [4, 3] : []))
        )
        .overlay(alignment: .topTrailing) {
            if isHovered && !isEmpty {
                Button(action: onClear) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 12))
                        .foregroundColor(DS.textTertiary)
                }
                .buttonStyle(.plain)
                .padding(3)
                .accessibilityLabel("Clear slot \(index + 1)")
            }
        }
        .onHover { isHovered = $0 }
        // Drag가 어려운 키보드·VoiceOver 사용자를 위한 동일 기능 메뉴. 이 칸에 놓을 수 있는 위젯만 보인다.
        .contextMenu {
            ForEach(choices, id: \.self) { choice in
                Button(NotchSettingsView.widgetName(choice)) { _ = onAssign(choice) }
            }
            if !isEmpty {
                Divider()
                Button("Clear Slot", action: onClear)
            }
        }
        // VoiceOver rotor actions: drag/drop 없이 배치·비우기 가능.
        .accessibilityActions {
            ForEach(choices, id: \.self) { choice in
                Button("Place \(NotchSettingsView.widgetName(choice))") { _ = onAssign(choice) }
            }
            Button("Clear Slot", action: onClear)
        }
        // 배치된 위젯은 슬롯에서 직접 끌어 다른 슬롯으로 옮길 수 있다.
        .draggable(widget.rawValue)
        .dropDestination(for: String.self) { items, _ in
            guard let raw = items.first, let dropped = NotchWidget(rawValue: raw) else {
                return false
            }
            return onAssign(dropped)
        } isTargeted: {
            isDropTargeted = $0
        }
        .accessibilityLabel(
            "Slot \(index + 1): \(NotchSettingsView.widgetName(widget))"
        )
        .help(isShelfSlot ? "Default slot: Screenshots or Downloads" : "Widget slot")
    }
}

/// 배치 가능한 위젯 팔레트 칩. 슬롯으로 드래그해 넣는다.
private struct WidgetPaletteChip: View {
    let widget: NotchWidget
    let isPlaced: Bool

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: NotchSettingsView.widgetSymbol(widget))
                .font(DS.captionFont)
                .foregroundColor(DS.accent)
            Text(NotchSettingsView.widgetName(widget))
                .font(DS.captionFont)
                .foregroundColor(DS.textPrimary)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(
            Capsule().fill(DS.cardBg)
        )
        .overlay(Capsule().strokeBorder(DS.border, lineWidth: 1))
        .opacity(isPlaced ? 0.45 : 1)
        .draggable(widget.rawValue)
        .help(
            isPlaced
                ? "Already placed — drag to move it to another slot."
                : "Drag into a slot to place this widget."
        )
        .accessibilityLabel("\(NotchSettingsView.widgetName(widget)) widget")
    }
}

/// Notch 탭의 스크린샷 폴더 행: 선반이 읽는 macOS 스크린샷 저장 폴더. 읽기만 하고, 바꾸는 곳은
/// 스크린샷 앱(Options → Other Location…)이다. 앱이 다시 활성화될 때 새 경로를 읽는다.
/// Dock 섹션의 Slots·CPU, Memory & Storage 아래 한 행으로 들어간다.
struct ScreenshotFolderRow: View {
    @State private var folder = ScreenshotShelf.directory()

    var body: some View {
        SettingsRow(
            title: "Screenshot Folder", subtitle: subtitle,
            help: "\(folder.path)\nThe Screenshots shelf reads this folder. Chap only reads it; "
                + "change it in the Screenshot app (Options → Other Location…)."
        ) {
            HStack(spacing: 6) {
                Button("Show in Finder") { NSWorkspace.shared.open(folder) }
                    .controlSize(.small)
                Button("Change…") { ScreenshotShelf.openScreenshotApp() }
                    .controlSize(.small)
                    .help(
                        "Opens the Screenshot app. Choose Options → Other Location… "
                            + "to pick or make a folder, and Chap follows along.")
            }
        }
        .onAppear(perform: refresh)
        .onReceive(
            NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
        ) { _ in refresh() }
    }

    private func refresh() {
        let current = ScreenshotShelf.directory()
        if current != folder { folder = current }
    }

    private var subtitle: String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let path = ScreenshotShelfPolicy.displayPath(folder.path, home: home)
        guard ScreenshotShelfPolicy.isDesktop(folder.path, home: home) else { return path }
        // 데스크톱이면 다른 이미지도 선반에 올라온다. 전용 폴더를 권하되 강요하지 않는다.
        return "\(path) · every image here joins the shelf"
    }
}

extension NotchSettingsView {
    /// Text Tools 칸이 보여 줄 시간대. 노치에서는 바꾸지 않고 여기서만 고른다.
    fileprivate var textToolsSection: some View {
        Section {
            TextToolsTimeZonesRow(identifiers: $vm.textToolsTimeZones)
                .onChange(of: vm.textToolsTimeZones) { _, _ in onSave() }
        } header: {
            SettingsSectionHeader(
                title: "Text Tools", systemImage: "textformat",
                note: "For the Text Tools slot in the notch. Paste a time there to see it here."
            )
        }
    }
}

// MARK: - Text Tools Time Zones

/// Text Tools가 시간을 보여 줄 시간대(최대 4개). 고른 순서대로 결과에 나온다. 노치에서는 바꾸지 않고 여기서만 고른다.
private struct TextToolsTimeZonesRow: View {
    @Binding var identifiers: [String]

    private var canAdd: Bool { identifiers.count < TextToolsTimeZones.maximumCount }

    var body: some View {
        SettingsRow(
            title: "Time Zones",
            subtitle: "A pasted time shows in each, in this order.",
            help: "Up to \(TextToolsTimeZones.maximumCount). A time without a zone is read as UTC."
        ) {
            HStack(spacing: 6) {
                ForEach(identifiers, id: \.self) { id in
                    chip(id)
                }
                if canAdd { addMenu }
            }
            .fixedSize()
        }
    }

    private func chip(_ id: String) -> some View {
        let label =
            TimeZone(identifier: id).map { TextInspector.zoneLabel($0, includesCity: true) } ?? id
        return HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 12))
            Button {
                identifiers.removeAll { $0 == id }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(DS.textTertiary)
            }
            .buttonStyle(.plain)
            .help("Remove \(label)")
            .accessibilityLabel("Remove \(label)")
        }
        .padding(.horizontal, 8)
        .frame(height: 24)
        .background(Capsule().fill(DS.accentSoft))
        .overlay(Capsule().strokeBorder(DS.border, lineWidth: 0.5))
    }

    private var addMenu: some View {
        Menu {
            Button("UTC") { add("UTC") }
                .disabled(identifiers.contains("UTC"))
            Divider()
            ForEach(TextToolsTimeZones.groupedChoices(), id: \.region) { group in
                Menu(group.region) {
                    ForEach(group.identifiers, id: \.self) { id in
                        Button(Self.menuTitle(id)) { add(id) }
                            .disabled(identifiers.contains(id))
                    }
                }
            }
        } label: {
            Label("Add", systemImage: "plus")
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .help("Add a time zone")
    }

    private func add(_ id: String) {
        identifiers = TextToolsTimeZones.normalized(identifiers + [id])
    }

    /// 메뉴 이름: "Seoul — KST".
    private static func menuTitle(_ id: String) -> String {
        let city = id.split(separator: "/").dropFirst().joined(separator: " / ")
            .replacingOccurrences(of: "_", with: " ")
        let abbreviation = TimeZone(identifier: id)?.abbreviation() ?? ""
        return abbreviation.isEmpty ? city : "\(city) — \(abbreviation)"
    }
}

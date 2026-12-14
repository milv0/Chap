import Cocoa
import SwiftUI

/// Notch 탭. 노치 런처 전용 설정을 모아 두어 이후 노치 기능이 늘어나도
/// General이 비대해지지 않는다. 런처가 꺼져 있어도 다음에 쓸 Slots·아이콘·Notch Style을 미리 정할 수 있다.
struct NotchSettingsView: View {
    @ObservedObject var vm: SettingsViewModel
    let onSave: () -> Void

    /// 연결된 화면 중 하나라도 노치가 있으면 true. 판별 규칙은 ChapCore 정책을 따른다.
    /// (렌더 도구) 노치가 없는 환경에서도 세부 설정을 그린다.
    static var previewForcesNotch = false

    private static var hasNotchScreen: Bool {
        previewForcesNotch
            || NSScreen.screens.contains { screen in
                screen.hasNotch
            }
    }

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

    private var displayedPanelStyle: NotchPanelStyle {
        Self.displayedPanelStyle(
            stored: vm.notchPanelStyle, supportsLiquidGlass: Self.supportsLiquidGlass)
    }

    private var panelStyleBinding: Binding<NotchPanelStyle> {
        Binding(
            get: { displayedPanelStyle },
            set: { vm.notchPanelStyle = $0 })
    }

    /// 콘텐츠 박스 배경 기본 프리셋. Mist는 푸른 기가 도는 밝은 회색
    /// (#E8ECF8)으로, 밝은 배경용 텍스트/아이콘 대비가 자동 적용된다.
    private static let colorPresets: [(name: String, hex: String)] = [
        (name: "Black", hex: "#000000"),
        (name: "Mist", hex: "#E8ECF8"),
    ]

    private func saveAndPreviewNotchIcons() {
        onSave()
        guard vm.notchLauncherEnabled, !vm.isApplyingImportedConfig else { return }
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
        case .launchers: return "square.grid.2x2"
        case .drop: return "tray.and.arrow.down.fill"
        default: return "square.dashed"
        }
    }

    var body: some View {
        SettingsFormPage {
            Section {
                SettingsToggleRow(
                    title: "Show Launchers Under the Notch",
                    subtitle: Self.hasNotchScreen
                        ? "Hover the notch to open the dock."
                        : "No notch here: point at the middle of the menu bar.",
                    help: "The status bar menu keeps working either way.",
                    isOn: $vm.notchLauncherEnabled
                )
                .onChange(of: vm.notchLauncherEnabled) { _, _ in onSave() }
            }

            // Notch를 켜기 전에 Slots·아이콘·Notch Style을 미리 정할 수 있게 항상 보여 준다.
            Group {
                // 실제 노치 순서와 같은 단일 6칸 rail. 첫 두 선반은 잠금 표시로 고정임을 드러낸다.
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
                } header: {
                    SettingsSectionHeader(
                        title: "Slots", systemImage: "rectangle.split.3x1",
                        note: "The first two shelves stay in place. Click them to turn them off; "
                            + "drag or right-click slots 3–6.")
                }

                // 검정 띠 오른쪽 도구 아이콘, CPU·메모리 한 줄, 스크린샷 폴더. 모두 한 행짜리라 제목 없는 한 묶음에 둔다.
                Section {
                    SettingsRow(
                        title: "Notch Icons",
                        subtitle: "On the black strip, right of the Drop box."
                    ) {
                        HStack(spacing: 8) {
                            NotchIconToggleButton(
                                title: "Mirror", systemImage: "web.camera",
                                help: "Camera check only while open; nothing is recorded.",
                                isOn: $vm.notchMirrorEnabled
                            )
                            .onChange(of: vm.notchMirrorEnabled) { _, _ in
                                saveAndPreviewNotchIcons()
                            }

                            NotchIconToggleButton(
                                title: "Quick Note", systemImage: "note.text",
                                help:
                                    "Its Option shortcut lives in Tools and works with this icon off.",
                                isOn: $vm.notchQuickNoteEnabled
                            )
                            .onChange(of: vm.notchQuickNoteEnabled) { _, _ in
                                saveAndPreviewNotchIcons()
                            }

                            NotchIconToggleButton(
                                title: "Cover Screens", systemImage: "moon.fill",
                                help: "Its Option shortcut and message live in Tools.",
                                isOn: $vm.notchCoverScreensEnabled
                            )
                            .onChange(of: vm.notchCoverScreensEnabled) { _, _ in
                                saveAndPreviewNotchIcons()
                            }
                        }
                    }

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

                    // 도커 맨 아래 CPU·메모리 한 줄. 칸을 쓰지 않아 켜고 끄기만 한다.
                    SettingsToggleRow(
                        title: "CPU & Memory",
                        subtitle: "One thin line at the bottom of the dock.",
                        help: "Read every 2 seconds, only while the dock is open. "
                            + "No permission needed; nothing is recorded.",
                        isOn: $vm.notchSystemBar
                    )
                    .onChange(of: vm.notchSystemBar) { _, _ in saveAndPreviewNotchIcons() }

                    // 1번 칸 Screenshots 선반이 읽는 폴더. 한 행짜리라 따로 섹션을 두지 않는다.
                    ScreenshotFolderRow()
                }

                Section {
                    Picker("Style", selection: panelStyleBinding) {
                        Text("Custom").tag(NotchPanelStyle.custom)
                        if Self.supportsLiquidGlass {
                            Text("Glass").tag(NotchPanelStyle.glass)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: vm.notchPanelStyle) { _, _ in
                        notchController?.endOpacityPreview()
                        onSave()
                    }

                    if displayedPanelStyle == .glass {
                        // 재질(Clear/Regular) 다음에 밝기를 고른다. 밝기는 글자 버튼 대신 아이콘 셋이고,
                        // 재질과 독립이다. Picker 줄과 같은 행 레이아웃이라 높이가 맞는다.
                        Picker(
                            "Glass Material",
                            selection: $vm.notchGlassMaterial
                        ) {
                            Text("Clear").tag(NotchGlassMaterial.clear)
                            Text("Regular").tag(NotchGlassMaterial.regular)
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: vm.notchGlassMaterial) { _, _ in
                            onSave()
                            if vm.notchLauncherEnabled && !vm.isApplyingImportedConfig {
                                notchController?.previewGlassMaterial()
                            }
                        }
                        .help("Clear is see-through; Regular adds contrast.")

                        LabeledContent("Glass Appearance") {
                            GlassAppearanceIconPicker(selection: $vm.notchGlassAppearance)
                        }
                        .onChange(of: vm.notchGlassAppearance) { _, _ in
                            onSave()
                            if vm.notchLauncherEnabled && !vm.isApplyingImportedConfig {
                                notchController?.previewGlassAppearance()
                            }
                        }

                    } else {
                        LabeledContent("Panel Opacity") {
                            Slider(
                                value: $vm.notchPanelOpacity,
                                in: Config.notchPanelOpacityRange
                            ) { editing in
                                // 드래그 시작 시 패널을 띄워 고정하고,
                                // 놓는 순간 고정을 풀고 저장한다.
                                if editing, vm.notchLauncherEnabled {
                                    notchController?.beginOpacityPreview()
                                } else if !editing {
                                    notchController?.endOpacityPreview()
                                    onSave()
                                }
                            }
                            Text("\(Int(vm.notchPanelOpacity * 100))%")
                                .font(.caption)
                                .foregroundColor(DS.textSecondary)
                                .frame(width: 38, alignment: .trailing)
                                .monospacedDigit()
                        }
                        .onChange(of: vm.notchPanelOpacity) { _, newValue in
                            // 드래그 중 실시간 반영.
                            if vm.notchLauncherEnabled && !vm.isApplyingImportedConfig {
                                notchController?.updateOpacityPreview(newValue)
                            }
                        }

                        HStack {
                            Text("Panel Color")
                            Spacer()
                            // 기본 프리셋: 검정(노치 연장)과 밝은 Mist(#E8ECF8).
                            ForEach(Self.colorPresets, id: \.hex) { preset in
                                ColorPresetSwatch(
                                    name: preset.name, hex: preset.hex,
                                    isSelected: vm.notchPanelColorHex == preset.hex
                                ) {
                                    vm.notchPanelColorHex = preset.hex
                                }
                            }
                            ColorPicker(
                                "",
                                selection: Binding(
                                    get: {
                                        NotchDockStyle.color(
                                            fromHex: vm.notchPanelColorHex)
                                    },
                                    set: {
                                        vm.notchPanelColorHex = NotchDockStyle.hex(
                                            from: $0)
                                    }
                                ),
                                supportsOpacity: false
                            )
                            .labelsHidden()
                        }
                        .onChange(of: vm.notchPanelColorHex) { _, newValue in
                            onSave()
                            if vm.notchLauncherEnabled && !vm.isApplyingImportedConfig {
                                notchController?.previewCustomColor(newValue)
                            }
                        }

                    }

                    // 스타일(Custom·Glass)과 무관하게 보이는 빛이라 스타일 줄들 아래에 둔다.
                    notchGlowRow
                    notchGlowMomentsRow
                } header: {
                    SettingsSectionHeader(
                        title: "Notch Style", systemImage: "paintpalette",
                        note: vm.notchLauncherEnabled
                            ? "Changes preview live under the notch."
                            : "Ready for the next time you turn the launcher on.")
                }
            }
        }
    }
}

extension NotchSettingsView {
    /// 노치 빛: 왼쪽에 제목·설명, 오른쪽에 색 두 개와 켜기 스위치. 꺼져 있으면 색은 흐리게 막는다.
    /// 바꾸면 노치 둘레에 한 번 빛내 보인다(노치 런처가 켜져 있을 때).
    fileprivate var notchGlowRow: some View {
        SettingsRow(
            title: "Notch Glow",
            subtitle: "Glows when Keep Awake or a timer starts or ends.",
            help: "The notch glows for a moment when Keep Awake or a timer starts or ends, "
                + "and the dock glows while you drop files on it. Nothing else changes."
        ) {
            HStack(spacing: 8) {
                ForEach(NotchGlowPalette.allCases, id: \.self) { palette in
                    GlowPaletteButton(
                        palette: palette, isSelected: vm.notchGlowPalette == palette
                    ) {
                        vm.notchGlowPalette = palette
                    }
                }
                .disabled(!vm.notchGlowEnabled)
                .opacity(vm.notchGlowEnabled ? 1 : 0.45)
                Toggle("Notch Glow", isOn: $vm.notchGlowEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .padding(.leading, 4)
            }
        }
        .onChange(of: vm.notchGlowEnabled) { _, isOn in
            onSave()
            if isOn { previewGlow() }
        }
        .onChange(of: vm.notchGlowPalette) { _, _ in
            onSave()
            previewGlow()
        }
    }

    /// Keep Awake·Timer 시작과 끝 말고도 노치가 한 번 빛나는 순간들. Timer가 다 되면 늘 빛난다.
    fileprivate var notchGlowMomentsRow: some View {
        SettingsRow(
            title: "Also Glow When",
            subtitle: "Once, for a moment.",
            help: "New Files: a screenshot or download lands in a shelf on the notch. "
                + "Windows: a launcher puts a window in place. "
                + "On the Hour: at the top of every hour. A finished timer always glows."
        ) {
            HStack(spacing: 6) {
                GlowMomentChip(title: "New Files", isOn: $vm.notchGlowArrivals)
                GlowMomentChip(title: "Windows", isOn: $vm.notchGlowSnaps)
                GlowMomentChip(title: "On the Hour", isOn: $vm.notchGlowHourly)
            }
            .disabled(!vm.notchGlowEnabled)
            .opacity(vm.notchGlowEnabled ? 1 : 0.45)
        }
        .onChange(of: vm.notchGlowArrivals) { _, _ in onSave() }
        .onChange(of: vm.notchGlowSnaps) { _, _ in onSave() }
        .onChange(of: vm.notchGlowHourly) { _, _ in onSave() }
    }

    private func previewGlow() {
        guard vm.notchLauncherEnabled, vm.notchGlowEnabled, !vm.isApplyingImportedConfig
        else { return }
        // 실제 순간과 같은 자리에 빛낸다: 도커가 펼쳐져 있으면 검정 띠, 접혀 있으면 노치와 옆 배지.
        if notchController?.flashStripGlow(palette: vm.notchGlowPalette, moment: .preview) == true {
            return
        }
        NotchBeamFlash.show(palette: vm.notchGlowPalette, around: notchController?.glowOutline())
    }
}

/// 노치가 한 번 빛나는 순간 하나를 켜고 끄는 칩(General의 Menu Sections 칩과 같은 모양).
private struct GlowMomentChip: View {
    let title: String
    @Binding var isOn: Bool
    @State private var isHovered = false

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(isOn ? DS.accent : DS.textSecondary)
                // 칩 이름은 줄이지 않는다. 줄이 좁으면 왼쪽 설명이 먼저 줄어든다.
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 10)
                .frame(height: 26)
                .background(isOn ? DS.accentSoft : isHovered ? DS.border.opacity(0.25) : .clear)
                .overlay {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(isOn ? DS.accent : DS.border, lineWidth: 1)
                }
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel("Glow for \(title)")
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(isOn ? [.isToggle, .isSelected] : .isToggle)
    }
}

/// 노치 빛 색 하나. Notch Icons 버튼과 같은 64×34 모양에, 그 색이 흐르는 그라데이션 띠를 그린다.
private struct GlowPaletteButton: View {
    let palette: NotchGlowPalette
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovered = false

    private var swatch: LinearGradient {
        LinearGradient(
            colors: palette.colors(accent: DS.accentChoice).map { hex in
                Color(
                    red: Double((hex >> 16) & 0xFF) / 255,
                    green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
            }, startPoint: .leading, endPoint: .trailing)
    }

    var body: some View {
        Button(action: action) {
            Capsule()
                .fill(swatch)
                .frame(width: 40, height: 8)
                .frame(width: 64, height: 34)
                .background(
                    isSelected ? DS.accentSoft : isHovered ? DS.border.opacity(0.25) : .clear
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(isSelected ? DS.accent : DS.border, lineWidth: 1)
                }
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(palette == .chap ? "Accent: follows your accent color" : palette.title)
        .accessibilityLabel("\(palette.title) glow")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .onHover { isHovered = $0 }
    }
}

/// Status Bar Icon과 같은 선택 문법을 쓰는 독립 표시 토글. 셋을 동시에 켤 수 있다.
private struct NotchIconToggleButton: View {
    let title: String
    let systemImage: String
    let help: String
    @Binding var isOn: Bool
    @State private var isHovered = false

    private var backgroundColor: Color {
        if isOn { return DS.accentSoft }
        if isHovered { return DS.border.opacity(0.25) }
        return .clear
    }

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(isOn ? DS.accent : DS.textSecondary)
                .frame(width: 64, height: 34)
                .background(backgroundColor)
                .overlay {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(isOn ? DS.accent : DS.border, lineWidth: 1)
                }
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel("Show \(title) icon")
        .accessibilityValue(isOn ? "Shown" : "Hidden")
        .accessibilityAddTraits(isOn ? [.isToggle, .isSelected] : .isToggle)
        .onHover { isHovered = $0 }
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
            .launchers, .apps, .screenshots, .downloads, .awake, .todo,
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

/// Glass 밝기 고르기: System·Light·Dark를 아이콘 셋으로 보여준다. 고른 아이콘은 시스템 강조색 원 위에 흰색으로,
/// 나머지는 옅게 둔다. 이름은 툴팁과 VoiceOver로 전한다.
private struct GlassAppearanceIconPicker: View {
    @Binding var selection: NotchGlassAppearance

    private static let options: [(value: NotchGlassAppearance, name: String, icon: String)] = [
        (.system, "System", "circle.lefthalf.filled"),
        (.light, "Light", "sun.max.fill"),
        (.dark, "Dark", "moon.fill"),
    ]

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Self.options, id: \.name) { option in
                let isSelected = selection == option.value
                Button {
                    selection = option.value
                } label: {
                    Image(systemName: option.icon)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(isSelected ? Color.white : DS.textSecondary)
                        // 같은 섹션의 세그먼트 컨트롤과 높이·선택색을 맞춘다(시스템 강조색).
                        .frame(width: 24, height: 24)
                        .background(
                            Circle().fill(
                                isSelected ? DS.accent : Color.primary.opacity(0.06))
                        )
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help(option.value == .system ? "System: follows macOS" : option.name)
                .accessibilityLabel("\(option.name) glass appearance")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}

/// 콘텐츠 박스 배경 프리셋 스와치. 선택된 프리셋은 액센트 링으로 표시한다.
private struct ColorPresetSwatch: View {
    let name: String
    let hex: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(NotchDockStyle.color(fromHex: hex))
                .frame(width: 18, height: 18)
                .overlay(Circle().strokeBorder(DS.border, lineWidth: 1))
                .overlay(
                    Circle()
                        .strokeBorder(DS.accent, lineWidth: isSelected ? 2 : 0)
                        .padding(-3)
                )
        }
        .buttonStyle(.plain)
        .help(name)
        .accessibilityLabel("\(name) panel color preset")
    }
}

/// Notch 탭의 스크린샷 폴더 행: 선반이 읽는 macOS 스크린샷 저장 폴더. 읽기만 하고, 바꾸는 곳은
/// 스크린샷 앱(Options → Other Location…)이다. 앱이 다시 활성화될 때 새 경로를 읽는다.
/// 섹션 제목·메모 없이 Notch Icons와 같은 묶음에 한 행으로 들어가 세로 공간을 아낀다.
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

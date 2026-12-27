import Cocoa
import SwiftUI

// MARK: - Appearance Tab

/// Settings > Appearance 탭. 꾸미기만 모은다: 대표 색, 노치 도커 모양(Glass·Custom), 노치 빛, 메뉴 막대.
/// 노치 칸·띠 아이콘처럼 무엇이 보이는지는 Notch 탭, 앱 동작은 General 탭에 있다.
struct AppearanceSettingsView: View {
    @ObservedObject var vm: SettingsViewModel
    let onSave: () -> Void

    /// 메뉴 섹션 하나의 표시 여부. 끄면 hiddenMenuLaunchTypes에 들어가고 ⌥ 키는 그대로 동작한다.
    private func menuSectionBinding(_ type: LaunchType) -> Binding<Bool> {
        Binding(
            get: { !vm.hiddenMenuLaunchTypes.contains(type) },
            set: { isShown in
                if isShown {
                    vm.hiddenMenuLaunchTypes.remove(type)
                } else {
                    vm.hiddenMenuLaunchTypes.insert(type)
                }
                onSave()
            })
    }

    private static func menuSectionName(_ type: LaunchType) -> String {
        switch type {
        case .url: return "URL"
        case .app: return "App"
        case .finder: return "Finder"
        }
    }

    var body: some View {
        SettingsFormPage {
            Section {
                SettingsRow(
                    title: "Accent Color",
                    subtitle: "Buttons, selections, and the notch."
                ) {
                    AccentColorPicker(selection: vm.accentColor) { choice in
                        // 화면이 새 색으로 다시 그려지기 전에 먼저 바꿔 둔다(저장은 onChange가 한다).
                        DS.accentChoice = choice
                        vm.accentColor = choice
                    }
                }
                .onChange(of: vm.accentColor) { _, _ in onSave() }
            }

            Section {
                NotchStyleRows(vm: vm, onSave: onSave)
            } header: {
                SettingsSectionHeader(
                    title: "Notch Style", systemImage: "macbook",
                    note: "The look of the notch dock. Changes preview live under the notch.")
            }

            Section {
                NotchGlowRows(vm: vm, onSave: onSave)
            } header: {
                SettingsSectionHeader(
                    title: "Notch Glow", systemImage: "sparkles",
                    note: "A moment of light around the notch. It never stays lit.")
            }

            Section {
                SettingsToggleRow(
                    title: "Wag With CPU",
                    subtitle: "The busier your Mac, the faster Chap's tail.",
                    help: "Checks CPU and memory every 2 seconds. Chap rests below 10% CPU "
                        + "unless memory is nearly full. "
                        + "No permission needed; nothing is recorded.",
                    isOn: $vm.statusBarSealCPU
                )
                .onChange(of: vm.statusBarSealCPU) { _, _ in onSave() }

                SettingsRow(
                    title: "Menu Sections",
                    subtitle: "Hidden sections stay launchable with their ⌥ keys."
                ) {
                    HStack(spacing: 14) {
                        ForEach(LaunchType.allCases, id: \.self) { type in
                            Toggle(Self.menuSectionName(type), isOn: menuSectionBinding(type))
                        }
                    }
                    .toggleStyle(.checkbox)
                    .fixedSize()
                }
            } header: {
                SettingsSectionHeader(title: "Menu Bar", systemImage: "menubar.rectangle")
            }
        }
    }
}

/// 노치 도커 모양(Glass·Custom). Glass는 밝기만, Custom은 불투명도와 색을 고른다.
private struct NotchStyleRows: View {
    @ObservedObject var vm: SettingsViewModel
    let onSave: () -> Void

    /// 콘텐츠 박스 배경 기본 프리셋. Mist는 푸른 기가 도는 밝은 회색
    /// (#E8ECF8)으로, 밝은 배경용 텍스트/아이콘 대비가 자동 적용된다.
    private static let colorPresets: [(name: String, hex: String)] = [
        (name: "Black", hex: "#000000"),
        (name: "Mist", hex: "#E8ECF8"),
    ]

    /// 실시간 프리뷰용 컨트롤러. 설정 창은 AppDelegate가 소유한 컨트롤러를 빌린다.
    private var notchController: NotchLauncherController? {
        (NSApp.delegate as? AppDelegate)?.notchLauncher
    }

    private var displayedPanelStyle: NotchPanelStyle {
        NotchSettingsView.displayedPanelStyle(
            stored: vm.notchPanelStyle, supportsLiquidGlass: NotchSettingsView.supportsLiquidGlass)
    }

    private var panelStyleBinding: Binding<NotchPanelStyle> {
        Binding(
            get: { displayedPanelStyle },
            set: { vm.notchPanelStyle = $0 })
    }

    var body: some View {
        Picker("Style", selection: panelStyleBinding) {
            if NotchSettingsView.supportsLiquidGlass {
                Text("Glass").tag(NotchPanelStyle.glass)
            }
            Text("Custom").tag(NotchPanelStyle.custom)
        }
        .pickerStyle(.segmented)
        .help("The look of the notch dock.")
        .onChange(of: vm.notchPanelStyle) { _, _ in
            notchController?.endOpacityPreview()
            onSave()
        }

        if displayedPanelStyle == .glass {
            glassRows
        } else {
            customRows
        }
    }

    /// Glass 밝기. 재질은 늘 Regular라 고르지 않는다.
    private var glassRows: some View {
        Picker("Glass Appearance", selection: $vm.notchGlassAppearance) {
            Text("System").tag(NotchGlassAppearance.system)
            Text("Light").tag(NotchGlassAppearance.light)
            Text("Dark").tag(NotchGlassAppearance.dark)
        }
        .pickerStyle(.segmented)
        .onChange(of: vm.notchGlassAppearance) { _, _ in
            onSave()
            if !vm.isApplyingImportedConfig {
                notchController?.previewGlassAppearance()
            }
        }
        .help("System follows macOS.")
    }

    /// Custom 패널의 불투명도와 색.
    @ViewBuilder
    private var customRows: some View {
        LabeledContent("Panel Opacity") {
            Slider(
                value: $vm.notchPanelOpacity,
                in: Config.notchPanelOpacityRange
            ) { editing in
                // 드래그 시작 시 패널을 띄워 고정하고, 놓는 순간 고정을 풀고 저장한다.
                if editing {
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
            if !vm.isApplyingImportedConfig {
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
                    get: { NotchDockStyle.color(fromHex: vm.notchPanelColorHex) },
                    set: { vm.notchPanelColorHex = NotchDockStyle.hex(from: $0) }
                ),
                supportsOpacity: false
            )
            .labelsHidden()
        }
        .onChange(of: vm.notchPanelColorHex) { _, newValue in
            onSave()
            if !vm.isApplyingImportedConfig {
                notchController?.previewCustomColor(newValue)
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

/// 노치 빛: 켜기, 색, 그 밖에 한 번 빛나는 순간. 바꾸면 노치 둘레에 한 번 빛내 보인다.
private struct NotchGlowRows: View {
    @ObservedObject var vm: SettingsViewModel
    let onSave: () -> Void

    private var notchController: NotchLauncherController? {
        (NSApp.delegate as? AppDelegate)?.notchLauncher
    }

    var body: some View {
        SettingsToggleRow(
            title: "Notch Glow",
            subtitle: "Glows when Keep Awake or a timer starts or ends.",
            help: "The notch glows for a moment when Keep Awake or a timer starts or ends, "
                + "and the dock glows while you drop files on it. Nothing else changes.",
            isOn: $vm.notchGlowEnabled
        )
        .onChange(of: vm.notchGlowEnabled) { _, isOn in
            onSave()
            if isOn { previewGlow() }
        }

        if vm.notchGlowEnabled {
            Picker("Glow Color", selection: $vm.notchGlowPalette) {
                ForEach(NotchGlowPalette.allCases, id: \.self) { palette in
                    Text(palette.title).tag(palette)
                }
            }
            .pickerStyle(.segmented)
            .help("Accent flows in shades of your accent color.")
            .onChange(of: vm.notchGlowPalette) { _, _ in
                onSave()
                previewGlow()
            }

            // Keep Awake·Timer 시작과 끝 말고도 한 번 빛나는 순간들. Timer가 다 되면 늘 빛난다.
            SettingsRow(
                title: "Also Glow When",
                subtitle: "Once, for a moment.",
                help: "New Files: a screenshot or download lands in a shelf on the notch. "
                    + "Windows: a launcher puts a window in place. "
                    + "On the Hour: at the top of every hour. A finished timer always glows."
            ) {
                HStack(spacing: 14) {
                    Toggle("New Files", isOn: $vm.notchGlowArrivals)
                    Toggle("Windows", isOn: $vm.notchGlowSnaps)
                    Toggle("On the Hour", isOn: $vm.notchGlowHourly)
                }
                .toggleStyle(.checkbox)
                .fixedSize()
            }
            .onChange(of: vm.notchGlowArrivals) { _, _ in onSave() }
            .onChange(of: vm.notchGlowSnaps) { _, _ in onSave() }
            .onChange(of: vm.notchGlowHourly) { _, _ in onSave() }
        }
    }

    private func previewGlow() {
        guard vm.notchGlowEnabled, !vm.isApplyingImportedConfig
        else { return }
        // 실제 순간과 같은 자리에 빛낸다: 도커가 펼쳐져 있으면 검정 띠, 접혀 있으면 노치와 옆 배지.
        if notchController?.flashStripGlow(palette: vm.notchGlowPalette, moment: .preview) == true {
            return
        }
        NotchBeamFlash.show(palette: vm.notchGlowPalette, around: notchController?.glowOutline())
    }
}

// MARK: - Accent Color

/// 대표 색 점 일곱 개. macOS 설정 → 화면 모드의 강조 색처럼 둥근 점을 누르고, 고른 점에 고리를 두른다.
private struct AccentColorPicker: View {
    let selection: AccentColorChoice
    let onSelect: (AccentColorChoice) -> Void

    var body: some View {
        HStack(spacing: 8) {
            ForEach(AccentColorChoice.allCases, id: \.self) { choice in
                AccentColorDot(
                    choice: choice, isSelected: choice == selection,
                    action: { onSelect(choice) })
            }
        }
    }
}

private struct AccentColorDot: View {
    let choice: AccentColorChoice
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        let color = Color(nsColor: DS.nsColor(hex: choice.hex))
        Button(action: action) {
            Circle()
                .fill(color)
                .frame(width: 16, height: 16)
                .overlay(Circle().stroke(Color.black.opacity(0.12), lineWidth: 0.5))
                .padding(3)
                .overlay(Circle().stroke(isSelected ? color : .clear, lineWidth: 2))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(choice.title)
        .accessibilityLabel("\(choice.title) accent color")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

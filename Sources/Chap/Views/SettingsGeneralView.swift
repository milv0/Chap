import Cocoa
import SwiftUI

// MARK: - General Tab

/// Settings > General 탭. 앱 자체에 관한 것만: App / Launching / Menu Bar, 그리고 버전 표시.
/// 기능(Quick Note·Cover Screens·Mirror) 설정은 Tools 탭, 노치 모양은 Notch 탭에 있다.
struct GeneralSettingsView: View {
    @ObservedObject var vm: SettingsViewModel
    @ObservedObject var updateController: UpdateController
    let onSave: () -> Void
    /// 버전 옆 앱 도구(안내·Q&A·더보기). Settings 본문이 시트를 띄워 처리한다.
    var onAppAction: (SettingsAppAction) -> Void = { _ in }

    /// 메뉴 섹션 표시 여부를 반전한다. 끄면 hiddenMenuLaunchTypes에 추가된다.
    private func toggleMenuSection(_ type: LaunchType) {
        if vm.hiddenMenuLaunchTypes.contains(type) {
            vm.hiddenMenuLaunchTypes.remove(type)
        } else {
            vm.hiddenMenuLaunchTypes.insert(type)
        }
        onSave()
    }

    private static func menuSectionName(_ type: LaunchType) -> String {
        switch type {
        case .url: return "URL"
        case .app: return "App"
        case .finder: return "Finder"
        }
    }

    private func showAbout() {
        if let delegate = NSApp.delegate as? AppDelegate {
            delegate.showAbout()
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            SettingsFormPage {
                // 앱 자체: 언제 켜지고 어떻게 업데이트되는지.
                Section {
                    SettingsToggleRow(
                        title: "Open at Login", subtitle: "Start Chap when you sign in.",
                        isOn: $vm.launchAtLogin
                    )
                    .onChange(of: vm.launchAtLogin) { _, _ in onSave() }

                    SettingsToggleRow(
                        title: "Check for Updates Automatically",
                        subtitle: updateController.canCheckForUpdates
                            ? "Once a day. You decide when to install."
                            : "Unavailable because update settings are incomplete.",
                        help: "Checks once per day and notifies you when an update is available.",
                        isOn: Binding(
                            get: { updateController.automaticallyChecksForUpdates },
                            set: { updateController.setAutomaticallyChecksForUpdates($0) })
                    )
                    .disabled(!updateController.canCheckForUpdates)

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
                } header: {
                    SettingsSectionHeader(title: "App", systemImage: "app.badge")
                }

                // 사이트를 여는 방식: 단축키와 창 위치 미리보기.
                Section {
                    SettingsToggleRow(
                        title: "Option-Key Triggers",
                        subtitle: "⌥. opens the menu, ⌥, opens Settings, ⌥(key) launches a site.",
                        help:
                            "Turn this off temporarily when another app needs Option-key combinations. "
                            + "Quick Note and Cover Screens shortcuts pause too.",
                        isOn: $vm.optionShortcutsEnabled
                    )
                    .onChange(of: vm.optionShortcutsEnabled) { _, _ in onSave() }

                    SettingsToggleRow(
                        title: "Guide Window",
                        subtitle: "Shows where a window will land while it opens.",
                        isOn: $vm.showGuideWindow
                    )
                    .onChange(of: vm.showGuideWindow) { _, _ in onSave() }
                } header: {
                    SettingsSectionHeader(
                        title: "Launching", systemImage: "arrow.up.forward.app",
                        note:
                            "Per-site keys live in Launchers; Quick Note and Cover Screens keys in Tools."
                    )
                }

                Section {
                    SettingsRow(
                        title: "Status Bar Icon",
                        subtitle: "Takes your accent color while Keep Awake runs."
                    ) {
                        HStack(spacing: 8) {
                            ForEach(StatusBarIconChoice.allCases, id: \.self) { choice in
                                StatusBarIconChoiceButton(
                                    choice: choice,
                                    isSelected: vm.statusBarIcon == choice,
                                    action: { vm.statusBarIcon = choice })
                            }
                        }
                    }
                    .onChange(of: vm.statusBarIcon) { _, _ in onSave() }

                    // 물범 아이콘일 때만 뜻이 있다. 다른 아이콘이면 흐리게 막아 두고 값은 그대로 둔다.
                    SettingsToggleRow(
                        title: "Wag With CPU",
                        subtitle: vm.statusBarIcon == .seal
                            ? "The busier your Mac, the faster Chap's tail."
                            : "Pick the seal icon to use this.",
                        help: "Checks CPU and memory every 2 seconds. Chap rests below 10% CPU "
                            + "unless memory is nearly full. "
                            + "No permission needed; nothing is recorded.",
                        isOn: $vm.statusBarSealCPU
                    )
                    .disabled(vm.statusBarIcon != .seal)
                    .onChange(of: vm.statusBarSealCPU) { _, _ in onSave() }

                    SettingsRow(
                        title: "Menu Sections",
                        subtitle: "Hidden sections stay launchable with their ⌥ keys."
                    ) {
                        HStack(spacing: 6) {
                            ForEach(LaunchType.allCases, id: \.self) { type in
                                MenuSectionChip(
                                    title: Self.menuSectionName(type),
                                    isOn: !vm.hiddenMenuLaunchTypes.contains(type),
                                    action: { toggleMenuSection(type) })
                            }
                        }
                    }
                } header: {
                    SettingsSectionHeader(title: "Menu Bar", systemImage: "menubar.rectangle")
                }
            }

            HStack(spacing: 8) {
                Button(action: showAbout) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 64, height: 64)
                }
                .buttonStyle(.plain)
                .help("About Chap")
                .accessibilityLabel("About Chap")
                Text("Chap \(Defaults.appVersion)")
                    .font(.callout)
                    .foregroundColor(DS.textSecondary)
                appActions
            }
            .padding(.bottom, 12)
        }
        .background(DS.surfaceBg)
    }

    /// 앱 도구. Apple 설정 창처럼 툴바에는 탭만 두고, 안내·Q&A·가져오기 같은 도구는 버전 옆에 모은다.
    private var appActions: some View {
        HStack(spacing: 12) {
            Text("·").foregroundColor(DS.textSecondary)
            Button("User Guide") { onAppAction(.guide) }
                .help("User Guide (⌘/)")
            Button("Q&A") { onAppAction(.qa) }
            Menu("More") {
                Button("Import from File…") { onAppAction(.importFile) }
                Button("Paste JSON…") { onAppAction(.pasteJSON) }
                Divider()
                Button("Export…") { onAppAction(.export) }
                Divider()
                Button("Report Bug…") { onAppAction(.reportBug) }
                Button("Restart App") { onAppAction(.restart) }
                Divider()
                Button("Uninstall…", role: .destructive) { onAppAction(.uninstall) }
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .help("Import, export, and app actions")
        }
        .buttonStyle(.link)
        .font(.callout)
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

// MARK: - Status Bar Icon Controls

private struct MenuSectionChip: View {
    let title: String
    let isOn: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(isOn ? DS.accent : DS.textTertiary)
                .padding(.horizontal, 10)
                .frame(height: 26)
                .background(
                    isOn ? DS.accentSoft : (isHovered ? DS.border.opacity(0.25) : .clear)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7)
                        .stroke(isOn ? DS.accent.opacity(0.6) : DS.border, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 7))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(isOn ? "Shown in the menu" : "Hidden from the menu")
        .accessibilityLabel("\(title) menu section")
        .accessibilityValue(isOn ? "Shown" : "Hidden")
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .onHover { isHovered = $0 }
    }
}

private struct StatusBarIconPreview: View {
    let choice: StatusBarIconChoice
    let color: Color

    var body: some View {
        Group {
            switch choice {
            case .lightning:
                Image(systemName: "bolt.fill")
                    .resizable()
                    .scaledToFit()
            case .seal:
                // 메뉴 막대와 같은 실루엣을 1pt = 1칸 그대로(보간 없이) 보여 준다.
                Image(nsImage: AppDelegate.sealStatusBarImage())
                    .renderingMode(.template)
                    .interpolation(.none)
            }
        }
        .foregroundColor(color)
        .frame(width: choice == .seal ? 26 : 20, height: 20)
    }
}

private struct StatusBarIconChoiceButton: View {
    let choice: StatusBarIconChoice
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovered = false

    private var title: String {
        switch choice {
        case .lightning: return "Lightning icon"
        case .seal: return "Seal icon"
        }
    }

    private var backgroundColor: Color {
        if isSelected { return DS.accentSoft }
        if isHovered { return DS.border.opacity(0.25) }
        return .clear
    }

    private var borderColor: Color {
        isSelected ? DS.accent : DS.border
    }

    var body: some View {
        Button(action: action) {
            StatusBarIconPreview(
                choice: choice,
                color: isSelected ? DS.accent : DS.textSecondary
            )
            .frame(width: 64, height: 34)
            .background(backgroundColor)
            .overlay {
                RoundedRectangle(cornerRadius: 6)
                    .stroke(borderColor, lineWidth: 1)
            }
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .onHover { isHovered = $0 }
    }
}

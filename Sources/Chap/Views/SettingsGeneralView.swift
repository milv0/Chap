import Cocoa
import SwiftUI

// MARK: - General Tab

/// Settings > General 탭. 앱 자체에 관한 것만: App / Launching, 그리고 버전 표시.
/// 색·노치 모양·노치 빛·Menu Bar는 Appearance 탭, ⌥ 기능은 Tools 탭, 노치 칸·Text Tools는 Notch 탭에 있다.
struct GeneralSettingsView: View {
    @ObservedObject var vm: SettingsViewModel
    @ObservedObject var updateController: UpdateController
    let onSave: () -> Void
    /// 버전 옆 앱 도구(안내·Q&A·더보기). Settings 본문이 시트를 띄워 처리한다.
    var onAppAction: (SettingsAppAction) -> Void = { _ in }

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
                            "Launcher keys are in Launchers; Center Window, Quick Note, and Cover Screens keys in Tools."
                    )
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

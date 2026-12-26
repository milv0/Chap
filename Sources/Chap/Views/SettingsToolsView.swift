import AppKit
import SwiftUI

// MARK: - Tools Tab

/// Settings > Tools 탭. 노치 없이도 쓰는 기능(⌥ 단축키·메뉴바로 여는 것)의 설정: Center Window, Quick Note,
/// Cover Screens, 그리고 메뉴 막대(물범 꼬리·메뉴 섹션).
/// 노치에서만 쓰는 기능(Mirror, Screenshots 선반 폴더 등)은 Notch 탭에 둔다. 빈 섹션은 만들지 않는다.
struct ToolsSettingsView: View {
    static let flushPendingSave = Notification.Name("ChapToolsFlushPendingSave")
    static let discardPendingSave = Notification.Name("ChapToolsDiscardPendingSave")

    @ObservedObject var vm: SettingsViewModel
    let onSave: () -> Void

    private var quickNoteConflictMessage: String? {
        guard let key = vm.notchQuickNoteShortcut,
            let conflict = QuickNoteShortcutPolicy.conflict(for: key, sites: vm.sites)
        else { return nil }
        return QuickNoteShortcutPolicy.conflictMessage(conflict, key: key)
    }

    private var coverScreensConflictMessage: String? {
        guard let key = vm.coverScreensShortcut,
            let conflict = CoverScreensPolicy.conflict(
                for: key, sites: vm.sites, quickNoteKey: vm.notchQuickNoteShortcut)
        else { return nil }
        return QuickNoteShortcutPolicy.conflictMessage(conflict, key: key)
    }

    private var centerWindowConflictMessage: String? {
        guard let key = vm.centerWindowShortcut,
            let conflict = CenterWindowPolicy.conflict(
                for: key, sites: vm.sites, quickNoteKey: vm.notchQuickNoteShortcut,
                coverScreensKey: vm.coverScreensShortcut)
        else { return nil }
        return QuickNoteShortcutPolicy.conflictMessage(conflict, key: key)
    }

    /// 문구 저장은 마지막 입력 0.6초 뒤에 한 번. 키마다 config를 다시 쓰지 않는다.
    @State private var messageSave: DispatchWorkItem?

    private func scheduleMessageSave() {
        messageSave?.cancel()
        let work = DispatchWorkItem { commitMessage() }
        messageSave = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6, execute: work)
    }

    private func commitMessage() {
        guard messageSave != nil else { return }
        messageSave?.cancel()
        messageSave = nil
        let cleaned = CoverScreensPolicy.cleanedMessage(vm.coverScreensMessage)
        if cleaned != vm.coverScreensMessage { vm.coverScreensMessage = cleaned }
        onSave()
    }

    private func reveal(_ url: URL) {
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        NSWorkspace.shared.open(url)
    }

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
            // 한 행짜리라 제목 없이 둔다. 설명은 행 부제와 툴팁에.
            Section {
                SettingsRow(
                    title: "Center Window",
                    subtitle: "Snaps the front window to the middle of your screen.",
                    conflictMessage: centerWindowConflictMessage,
                    help: "Press ⌥ and this key anywhere. The window keeps its size and moves to "
                        + "the screen under the pointer. Clear the key to turn it off."
                ) {
                    OptionKeyField(
                        key: $vm.centerWindowShortcut,
                        accessibilityLabel: "Center Window shortcut key")
                }
                .onChange(of: vm.centerWindowShortcut) { _, _ in onSave() }
            }

            Section {
                SettingsRow(
                    title: "Shortcut", subtitle: "Opens the note window under the notch.",
                    conflictMessage: quickNoteConflictMessage,
                    help: "Press ⌥ and this key anywhere. Clear it to turn the shortcut off."
                ) {
                    OptionKeyField(
                        key: $vm.notchQuickNoteShortcut,
                        accessibilityLabel: "Quick Note shortcut key")
                }
                .onChange(of: vm.notchQuickNoteShortcut) { _, _ in onSave() }

                SettingsRow(
                    title: "Backups",
                    subtitle: "The last ten versions of each page, kept before each overwrite.",
                    help: "Opens the folder in Finder."
                ) {
                    Button("Show in Finder") { reveal(QuickNoteStore().backupDirectoryURL) }
                        .controlSize(.small)
                }
            } header: {
                SettingsSectionHeader(
                    title: "Quick Note", systemImage: "note.text",
                    note: "Seven pages, saved as you type in ~/Library/Application Support/Chap.")
            }

            Section {
                SettingsRow(
                    title: "Shortcut", subtitle: "Covers every screen in black.",
                    conflictMessage: coverScreensConflictMessage,
                    help: "Press ⌥ and this key anywhere. Clear it to turn the shortcut off; "
                        + "the menu bar item stays."
                ) {
                    OptionKeyField(
                        key: $vm.coverScreensShortcut,
                        accessibilityLabel: "Cover Screens shortcut key")
                }
                .onChange(of: vm.coverScreensShortcut) { _, _ in onSave() }

                // 가림막 시계 아래에 띄울 한 줄. 비우면 아무것도 띄우지 않는다.
                SettingsRow(
                    title: "Message",
                    subtitle: "Shown under the clock while your screens are covered.",
                    help: "One line, up to \(CoverScreensPolicy.messageMaxLength) characters. "
                        + "Leave it empty for none."
                ) {
                    TextField(
                        "Message",
                        text: Binding(
                            get: { vm.coverScreensMessage ?? "" },
                            set: { newValue in
                                // 입력 중에는 앞뒤 공백을 지우지 않아야 단어 사이 띄어쓰기가 된다.
                                let limited = String(
                                    newValue.prefix(CoverScreensPolicy.messageMaxLength))
                                vm.coverScreensMessage =
                                    limited.trimmingCharacters(in: .whitespaces).isEmpty
                                    ? nil : limited
                            }),
                        prompt: Text("Back in 10 minutes")
                    )
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 200)
                    .accessibilityLabel("Cover Screens message")
                }
                // 키 입력마다 저장하지 않고, 칸을 떠날 때·Enter를 칠 때 정리해 저장한다.
                .onSubmit { commitMessage() }
                .onChange(of: vm.coverScreensMessage) { _, _ in scheduleMessageSave() }

                // 걷는 법은 정해져 있어 바꿀 칸이 없다: ⌥ 한 번, 잊으면 아무 키나 10번.
                SettingsRow(
                    title: "Come Back",
                    subtitle: "Tap ⌥ Option. Forgot? Press any key 10 times quickly.",
                    help: "Tap Option by itself, with no other key. Holding it down while you "
                        + "press another key does not count."
                ) {
                    Text("⌥ Option")
                        .font(.system(size: 13, weight: .medium))
                        .padding(.horizontal, 8)
                        .frame(height: 22)
                        .background(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(Color(nsColor: .textBackgroundColor))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .strokeBorder(Color(nsColor: .separatorColor), lineWidth: 1)
                        )
                        .accessibilityLabel("Option key")
                }
            } header: {
                SettingsSectionHeader(
                    title: "Cover Screens", systemImage: "moon.fill",
                    note: "A cover, not a lock: no password. "
                        + "Use macOS Lock Screen (⌃⌘Q) to secure your Mac.")
            }

            Section {
                TextToolsTimeZonesRow(identifiers: $vm.textToolsTimeZones)
                    .onChange(of: vm.textToolsTimeZones) { _, _ in onSave() }
            } header: {
                SettingsSectionHeader(
                    title: "Text Tools", systemImage: "textformat",
                    note: "For the Text Tools slot in the notch. Paste a time there to see it here."
                )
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
        .onReceive(NotificationCenter.default.publisher(for: Self.flushPendingSave)) { _ in
            commitMessage()
        }
        .onReceive(NotificationCenter.default.publisher(for: Self.discardPendingSave)) { _ in
            messageSave?.cancel()
            messageSave = nil
        }
        .onDisappear { commitMessage() }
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

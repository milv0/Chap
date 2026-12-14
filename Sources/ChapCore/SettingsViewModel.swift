import Foundation

/// 설정창이 저장을 요청할 때 넘기는 전체 설정. `Config` 하나를 감싸고, 읽기 편하게 필드를 그대로 노출한다.
public struct SettingsPayload {
    public let config: Config

    public init(config: Config) { self.config = config }

    public var sites: [Site] { config.sites }
    public var showGuideWindow: Bool { config.showGuideWindow }
    public var launchAtLogin: Bool { config.launchAtLogin }
    public var optionShortcutsEnabled: Bool { config.optionShortcutsEnabled }
    public var statusBarIcon: StatusBarIconChoice { config.statusBarIcon }
    public var statusBarSealCPU: Bool { config.statusBarSealCPU }
    public var accentColor: AccentColorChoice { config.accentColor }
    public var hiddenMenuLaunchTypes: Set<LaunchType> { config.hiddenMenuLaunchTypes }
    public var notchLauncherEnabled: Bool { config.notchLauncherEnabled }
    public var notchPanelStyle: NotchPanelStyle { config.notchPanelStyle }
    public var notchGlassAppearance: NotchGlassAppearance { config.notchGlassAppearance }
    public var notchGlassMaterial: NotchGlassMaterial { config.notchGlassMaterial }
    public var notchPanelOpacity: Double { config.notchPanelOpacity }
    public var notchPanelColorHex: String { config.notchPanelColorHex }
    public var notchMirrorEnabled: Bool { config.notchMirrorEnabled }
    public var notchQuickNoteEnabled: Bool { config.notchQuickNoteEnabled }
    public var notchCoverScreensEnabled: Bool { config.notchCoverScreensEnabled }
    public var notchGlowEnabled: Bool { config.notchGlowEnabled }
    public var notchGlowPalette: NotchGlowPalette { config.notchGlowPalette }
    public var notchGlowArrivals: Bool { config.notchGlowArrivals }
    public var notchGlowSnaps: Bool { config.notchGlowSnaps }
    public var notchGlowHourly: Bool { config.notchGlowHourly }
    public var notchQuickNoteShortcut: String? { config.notchQuickNoteShortcut }
    public var coverScreensShortcut: String? { config.coverScreensShortcut }
    public var centerWindowShortcut: String? { config.centerWindowShortcut }
    public var coverScreensMessage: String? { config.coverScreensMessage }
    public var notchWidgets: [NotchWidget] { config.notchWidgets }
    public var notchSystemBar: Bool { config.notchSystemBar }
}

public final class SettingsViewModel: ObservableObject {
    @Published public var sites: [Site]
    @Published public var showGuideWindow: Bool
    @Published public var launchAtLogin: Bool
    @Published public var optionShortcutsEnabled: Bool
    @Published public var statusBarIcon: StatusBarIconChoice
    @Published public var statusBarSealCPU: Bool
    @Published public var accentColor: AccentColorChoice
    @Published public var hiddenMenuLaunchTypes: Set<LaunchType>
    @Published public var notchLauncherEnabled: Bool
    @Published public var notchPanelStyle: NotchPanelStyle
    @Published public var notchGlassAppearance: NotchGlassAppearance
    @Published public var notchGlassMaterial: NotchGlassMaterial
    @Published public var notchPanelOpacity: Double
    @Published public var notchPanelColorHex: String
    @Published public var notchMirrorEnabled: Bool
    @Published public var notchQuickNoteEnabled: Bool
    @Published public var notchCoverScreensEnabled: Bool
    @Published public var notchGlowEnabled: Bool
    @Published public var notchGlowPalette: NotchGlowPalette
    @Published public var notchGlowArrivals: Bool
    @Published public var notchGlowSnaps: Bool
    @Published public var notchGlowHourly: Bool
    @Published public var notchQuickNoteShortcut: String?
    @Published public var coverScreensShortcut: String?
    @Published public var centerWindowShortcut: String?
    @Published public var coverScreensMessage: String?
    @Published public var notchWidgets: [NotchWidget]
    @Published public var notchSystemBar: Bool
    @Published public var originalSites: [Site]
    @Published public var originalGuide: Bool
    @Published public var originalLogin: Bool
    @Published public var originalOptionShortcutsEnabled: Bool
    @Published public var originalStatusBarIcon: StatusBarIconChoice
    @Published public var originalStatusBarSealCPU: Bool
    @Published public var originalAccentColor: AccentColorChoice
    @Published public var originalHiddenMenuLaunchTypes: Set<LaunchType>
    @Published public var originalNotchLauncherEnabled: Bool
    @Published public var originalNotchPanelStyle: NotchPanelStyle
    @Published public var originalNotchGlassAppearance: NotchGlassAppearance
    @Published public var originalNotchGlassMaterial: NotchGlassMaterial
    @Published public var originalNotchPanelOpacity: Double
    @Published public var originalNotchPanelColorHex: String
    @Published public var originalNotchWidgets: [NotchWidget]
    @Published public var originalNotchSystemBar: Bool
    @Published public var originalNotchMirrorEnabled: Bool
    @Published public var originalNotchQuickNoteEnabled: Bool
    @Published public var originalNotchCoverScreensEnabled: Bool
    @Published public var originalNotchGlowEnabled: Bool
    @Published public var originalNotchGlowPalette: NotchGlowPalette
    @Published public var originalNotchGlowArrivals: Bool
    @Published public var originalNotchGlowSnaps: Bool
    @Published public var originalNotchGlowHourly: Bool
    @Published public var originalNotchQuickNoteShortcut: String?
    @Published public var originalCoverScreensShortcut: String?
    @Published public var originalCenterWindowShortcut: String?
    @Published public var originalCoverScreensMessage: String?
    /// 저장 성공 시 true를 반환해야 함. 실패(false) 시 markSaved가 호출되지 않음.
    public var onSave: ((SettingsPayload) -> Bool)?
    /// Import가 저장된 전체 Config를 UI에 반영하는 동안 개별 onChange 저장을 막는다.
    public private(set) var isApplyingImportedConfig = false
    private let saveDebouncer: SaveDebouncer

    public var hasChanges: Bool {
        sites != originalSites || showGuideWindow != originalGuide
            || launchAtLogin != originalLogin
            || optionShortcutsEnabled != originalOptionShortcutsEnabled
            || statusBarIcon != originalStatusBarIcon
            || statusBarSealCPU != originalStatusBarSealCPU
            || accentColor != originalAccentColor
            || hiddenMenuLaunchTypes != originalHiddenMenuLaunchTypes
            || notchLauncherEnabled != originalNotchLauncherEnabled
            || notchPanelStyle != originalNotchPanelStyle
            || notchGlassAppearance != originalNotchGlassAppearance
            || notchGlassMaterial != originalNotchGlassMaterial
            || notchPanelOpacity != originalNotchPanelOpacity
            || notchPanelColorHex != originalNotchPanelColorHex
            || notchWidgets != originalNotchWidgets
            || notchSystemBar != originalNotchSystemBar
            || notchMirrorEnabled != originalNotchMirrorEnabled
            || notchQuickNoteEnabled != originalNotchQuickNoteEnabled
            || notchCoverScreensEnabled != originalNotchCoverScreensEnabled
            || notchGlowEnabled != originalNotchGlowEnabled
            || notchGlowPalette != originalNotchGlowPalette
            || notchGlowArrivals != originalNotchGlowArrivals
            || notchGlowSnaps != originalNotchGlowSnaps
            || notchGlowHourly != originalNotchGlowHourly
            || notchQuickNoteShortcut != originalNotchQuickNoteShortcut
            || coverScreensShortcut != originalCoverScreensShortcut
            || centerWindowShortcut != originalCenterWindowShortcut
            || coverScreensMessage != originalCoverScreensMessage
    }

    public func applyImportedConfig(_ config: Config) {
        isApplyingImportedConfig = true
        sites = config.sites
        showGuideWindow = config.showGuideWindow
        launchAtLogin = config.launchAtLogin
        optionShortcutsEnabled = config.optionShortcutsEnabled
        statusBarIcon = config.statusBarIcon
        statusBarSealCPU = config.statusBarSealCPU
        accentColor = config.accentColor
        hiddenMenuLaunchTypes = config.hiddenMenuLaunchTypes
        notchLauncherEnabled = config.notchLauncherEnabled
        notchPanelStyle = config.notchPanelStyle
        notchGlassAppearance = config.notchGlassAppearance
        notchGlassMaterial = config.notchGlassMaterial
        notchPanelOpacity = config.notchPanelOpacity
        notchPanelColorHex = config.notchPanelColorHex
        notchMirrorEnabled = config.notchMirrorEnabled
        notchQuickNoteEnabled = config.notchQuickNoteEnabled
        notchCoverScreensEnabled = config.notchCoverScreensEnabled
        notchGlowEnabled = config.notchGlowEnabled
        notchGlowPalette = config.notchGlowPalette
        notchGlowArrivals = config.notchGlowArrivals
        notchGlowSnaps = config.notchGlowSnaps
        notchGlowHourly = config.notchGlowHourly
        notchQuickNoteShortcut = config.notchQuickNoteShortcut
        coverScreensShortcut = config.coverScreensShortcut
        centerWindowShortcut = config.centerWindowShortcut
        coverScreensMessage = config.coverScreensMessage
        notchWidgets = config.notchWidgets
        notchSystemBar = config.notchSystemBar
        markSaved()
        DispatchQueue.main.async { [weak self] in self?.isApplyingImportedConfig = false }
    }

    public func markSaved() {
        originalSites = sites
        markGlobalsSaved()
    }

    /// General/Notch 즉시 저장 성공 후 global baseline만 갱신한다.
    /// 편집 중인 site draft는 `originalSites`와 분리해 unsaved 상태를 보존한다.
    public func markGlobalsSaved() {
        originalGuide = showGuideWindow
        originalLogin = launchAtLogin
        originalOptionShortcutsEnabled = optionShortcutsEnabled
        originalStatusBarIcon = statusBarIcon
        originalStatusBarSealCPU = statusBarSealCPU
        originalAccentColor = accentColor
        originalHiddenMenuLaunchTypes = hiddenMenuLaunchTypes
        originalNotchLauncherEnabled = notchLauncherEnabled
        originalNotchPanelStyle = notchPanelStyle
        originalNotchGlassAppearance = notchGlassAppearance
        originalNotchGlassMaterial = notchGlassMaterial
        originalNotchPanelOpacity = notchPanelOpacity
        originalNotchPanelColorHex = notchPanelColorHex
        originalNotchWidgets = notchWidgets
        originalNotchSystemBar = notchSystemBar
        originalNotchMirrorEnabled = notchMirrorEnabled
        originalNotchQuickNoteEnabled = notchQuickNoteEnabled
        originalNotchCoverScreensEnabled = notchCoverScreensEnabled
        originalNotchGlowEnabled = notchGlowEnabled
        originalNotchGlowPalette = notchGlowPalette
        originalNotchGlowArrivals = notchGlowArrivals
        originalNotchGlowSnaps = notchGlowSnaps
        originalNotchGlowHourly = notchGlowHourly
        originalNotchQuickNoteShortcut = notchQuickNoteShortcut
        originalCoverScreensShortcut = coverScreensShortcut
        originalCenterWindowShortcut = centerWindowShortcut
        originalCoverScreensMessage = coverScreensMessage
    }

    /// 유효한 현재 편집 상태를 debounce해 자동 저장한다.
    public func scheduleAutoSave() {
        saveDebouncer.schedule { [weak self] in
            guard let self else { return }
            let config = self.config
            guard validateConfig(config).isValid else { return }
            _ = self.persistCurrentState()
        }
    }

    public func flushPendingSave() {
        saveDebouncer.flush()
    }

    public func cancelPendingSave() {
        saveDebouncer.cancel()
    }

    @discardableResult
    public func persistCurrentState() -> Bool {
        let saved = onSave?(SettingsPayload(config: config)) ?? true
        if saved { markSaved() }
        return saved
    }

    /// 지금 편집 중인 값 전체를 `Config`로. 저장·검증·Export가 모두 이것을 쓴다.
    /// `notchCollapsedWidgets`는 설정창이 다루지 않는 이 Mac의 표시 선택이라 기본값으로 두고,
    /// AppDelegate가 저장 직전에 현재 값을 다시 채운다.
    public var config: Config {
        Config(
            showGuideWindow: showGuideWindow,
            launchAtLogin: launchAtLogin,
            optionShortcutsEnabled: optionShortcutsEnabled,
            statusBarIcon: statusBarIcon,
            statusBarSealCPU: statusBarSealCPU,
            accentColor: accentColor,
            hiddenMenuLaunchTypes: hiddenMenuLaunchTypes,
            notchLauncherEnabled: notchLauncherEnabled,
            notchPanelStyle: notchPanelStyle,
            notchGlassAppearance: notchGlassAppearance,
            notchGlassMaterial: notchGlassMaterial,
            notchPanelOpacity: notchPanelOpacity,
            notchPanelColorHex: notchPanelColorHex,
            notchMirrorEnabled: notchMirrorEnabled,
            notchQuickNoteEnabled: notchQuickNoteEnabled,
            notchCoverScreensEnabled: notchCoverScreensEnabled,
            notchGlowEnabled: notchGlowEnabled,
            notchGlowPalette: notchGlowPalette,
            notchGlowArrivals: notchGlowArrivals,
            notchGlowSnaps: notchGlowSnaps,
            notchGlowHourly: notchGlowHourly,
            notchQuickNoteShortcut: notchQuickNoteShortcut,
            coverScreensShortcut: coverScreensShortcut,
            centerWindowShortcut: centerWindowShortcut,
            coverScreensMessage: coverScreensMessage,
            notchWidgets: notchWidgets,
            notchSystemBar: notchSystemBar,
            sites: sites)
    }

    /// General·Notch·Tools 즉시 저장용 config. 편집 중 Launchers 초안 대신 마지막 저장 sites를 써서
    /// 잘못된 초안이 독립적인 전역 설정 저장을 막거나 함께 저장되지 않게 한다.
    public var globalsConfig: Config {
        var value = config
        value.sites = originalSites
        return value
    }

    /// 저장된 `Config`로 뷰 모델을 만든다. 필드를 하나씩 옮겨 적는 긴 호출을 대신한다.
    public convenience init(config: Config, saveDebouncer: SaveDebouncer = SaveDebouncer()) {
        self.init(
            sites: config.sites,
            showGuideWindow: config.showGuideWindow,
            launchAtLogin: config.launchAtLogin,
            optionShortcutsEnabled: config.optionShortcutsEnabled,
            statusBarIcon: config.statusBarIcon,
            statusBarSealCPU: config.statusBarSealCPU,
            accentColor: config.accentColor,
            hiddenMenuLaunchTypes: config.hiddenMenuLaunchTypes,
            notchLauncherEnabled: config.notchLauncherEnabled,
            notchPanelStyle: config.notchPanelStyle,
            notchGlassAppearance: config.notchGlassAppearance,
            notchGlassMaterial: config.notchGlassMaterial,
            notchPanelOpacity: config.notchPanelOpacity,
            notchPanelColorHex: config.notchPanelColorHex,
            notchMirrorEnabled: config.notchMirrorEnabled,
            notchQuickNoteEnabled: config.notchQuickNoteEnabled,
            notchCoverScreensEnabled: config.notchCoverScreensEnabled,
            notchGlowEnabled: config.notchGlowEnabled,
            notchGlowPalette: config.notchGlowPalette,
            notchGlowArrivals: config.notchGlowArrivals,
            notchGlowSnaps: config.notchGlowSnaps,
            notchGlowHourly: config.notchGlowHourly,
            notchQuickNoteShortcut: config.notchQuickNoteShortcut,
            coverScreensShortcut: config.coverScreensShortcut,
            centerWindowShortcut: config.centerWindowShortcut,
            coverScreensMessage: config.coverScreensMessage,
            notchWidgets: config.notchWidgets,
            notchSystemBar: config.notchSystemBar,
            saveDebouncer: saveDebouncer)
    }

    public init(
        sites: [Site], showGuideWindow: Bool = true,
        launchAtLogin: Bool = false,
        optionShortcutsEnabled: Bool = true,
        statusBarIcon: StatusBarIconChoice = .seal,
        statusBarSealCPU: Bool = false,
        accentColor: AccentColorChoice = .default,
        hiddenMenuLaunchTypes: Set<LaunchType> = [],
        notchLauncherEnabled: Bool = false,
        notchPanelStyle: NotchPanelStyle = .custom,
        notchGlassAppearance: NotchGlassAppearance = .system,
        notchGlassMaterial: NotchGlassMaterial = .regular,
        notchPanelOpacity: Double = Config.notchPanelOpacityDefault,
        notchPanelColorHex: String = Config.notchPanelColorHexDefault,
        notchMirrorEnabled: Bool = true,
        notchQuickNoteEnabled: Bool = true,
        notchCoverScreensEnabled: Bool = true,
        notchGlowEnabled: Bool = true,
        notchGlowPalette: NotchGlowPalette = .colorful,
        notchGlowArrivals: Bool = true,
        notchGlowSnaps: Bool = true,
        notchGlowHourly: Bool = false,
        notchQuickNoteShortcut: String? = QuickNoteShortcutPolicy.defaultKey,
        coverScreensShortcut: String? = CoverScreensPolicy.defaultShortcut,
        centerWindowShortcut: String? = CenterWindowPolicy.defaultKey,
        coverScreensMessage: String? = nil,
        notchWidgets: [NotchWidget] = NotchWidget.defaultSlots,
        notchSystemBar: Bool = true,
        saveDebouncer: SaveDebouncer = SaveDebouncer()
    ) {
        self.sites = sites
        self.showGuideWindow = showGuideWindow
        self.launchAtLogin = launchAtLogin
        self.optionShortcutsEnabled = optionShortcutsEnabled
        self.statusBarIcon = statusBarIcon
        self.statusBarSealCPU = statusBarSealCPU
        self.accentColor = accentColor
        self.hiddenMenuLaunchTypes = hiddenMenuLaunchTypes
        self.notchLauncherEnabled = notchLauncherEnabled
        self.notchPanelStyle = notchPanelStyle
        self.notchGlassAppearance = notchGlassAppearance
        self.notchGlassMaterial = notchGlassMaterial
        self.notchPanelOpacity = notchPanelOpacity
        self.notchPanelColorHex = notchPanelColorHex
        self.notchMirrorEnabled = notchMirrorEnabled
        self.notchQuickNoteEnabled = notchQuickNoteEnabled
        self.notchCoverScreensEnabled = notchCoverScreensEnabled
        self.notchGlowEnabled = notchGlowEnabled
        self.notchGlowPalette = notchGlowPalette
        self.notchGlowArrivals = notchGlowArrivals
        self.notchGlowSnaps = notchGlowSnaps
        self.notchGlowHourly = notchGlowHourly
        self.notchQuickNoteShortcut = QuickNoteShortcutPolicy.normalized(notchQuickNoteShortcut)
        self.coverScreensShortcut = QuickNoteShortcutPolicy.normalized(coverScreensShortcut)
        self.centerWindowShortcut = QuickNoteShortcutPolicy.normalized(centerWindowShortcut)
        self.coverScreensMessage = CoverScreensPolicy.cleanedMessage(coverScreensMessage)
        let placed = NotchWidget.normalizedSlots(notchWidgets)
        self.notchWidgets = placed
        self.notchSystemBar = notchSystemBar
        self.originalNotchSystemBar = notchSystemBar
        self.originalSites = sites
        self.originalGuide = showGuideWindow
        self.originalLogin = launchAtLogin
        self.originalOptionShortcutsEnabled = optionShortcutsEnabled
        self.originalStatusBarIcon = statusBarIcon
        self.originalStatusBarSealCPU = statusBarSealCPU
        self.originalAccentColor = accentColor
        self.originalHiddenMenuLaunchTypes = hiddenMenuLaunchTypes
        self.originalNotchLauncherEnabled = notchLauncherEnabled
        self.originalNotchPanelStyle = notchPanelStyle
        self.originalNotchGlassAppearance = notchGlassAppearance
        self.originalNotchGlassMaterial = notchGlassMaterial
        self.originalNotchPanelOpacity = notchPanelOpacity
        self.originalNotchPanelColorHex = notchPanelColorHex
        self.originalNotchMirrorEnabled = notchMirrorEnabled
        self.originalNotchQuickNoteEnabled = notchQuickNoteEnabled
        self.originalNotchCoverScreensEnabled = notchCoverScreensEnabled
        self.originalNotchGlowEnabled = notchGlowEnabled
        self.originalNotchGlowPalette = notchGlowPalette
        self.originalNotchGlowArrivals = notchGlowArrivals
        self.originalNotchGlowSnaps = notchGlowSnaps
        self.originalNotchGlowHourly = notchGlowHourly
        self.originalNotchQuickNoteShortcut = QuickNoteShortcutPolicy.normalized(
            notchQuickNoteShortcut)
        self.originalCoverScreensShortcut = QuickNoteShortcutPolicy.normalized(coverScreensShortcut)
        self.originalCenterWindowShortcut = QuickNoteShortcutPolicy.normalized(centerWindowShortcut)
        self.originalCoverScreensMessage = CoverScreensPolicy.cleanedMessage(coverScreensMessage)
        self.originalNotchWidgets = placed
        self.saveDebouncer = saveDebouncer
    }
}

import Foundation

public enum Defaults {
    /// 앱 번들의 CFBundleShortVersionString에서 읽음 (About 창 표시용).
    /// Info.plist / MARKETING_VERSION과 단일 소스로 유지된다.
    public static let appVersion: String =
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String)
        ?? "2.27.0"
    public static let configPath = NSString(string: "~/.chap.json").expandingTildeInPath
    /// 새로 추가한 사이트의 기본 이름 겸 "아직 미완성" 판별용 센티넬.
    /// placeholder 폐기·필수필드 검증·자동 네이밍 로직이 이 값을 기준으로 동작한다.
    public static let newSiteName = "New Launchable"
    public static let defaultWidth = 800
    public static let defaultHeight = 600
    public static let defaultWindowAspectRatio = 16.0 / 10.0

    /// 도메인 검증용 정규식. 리터럴이라 컴파일 타임에 유효성이 검증된다.
    public static let domainRegex = /^[a-zA-Z0-9._-]+$/
}

public enum LaunchType: String, Codable, CaseIterable {
    case url
    case app
    case finder

    /// 2.1에서 제거된 Shell launch type의 저장 문자열. 마이그레이션 판별에만 쓴다.
    public static let removedShellRawValue = "shell"
}

public struct WindowSizePreset: Equatable, Identifiable {
    /// 설정창 프리셋 목록의 탭. 실제 창 모양(가로가 긴지, 세로가 긴지)으로 나눈다.
    public enum Orientation: String, CaseIterable {
        case landscape
        case portrait

        public var label: String {
            switch self {
            case .landscape: return "Landscape"
            case .portrait: return "Portrait"
            }
        }
    }

    public let id: String
    public let label: String
    public let widthRatio: Double
    public let heightRatio: Double
    public let aspectRatio: Double?
    public var orientation: Orientation = .landscape

    public init(
        id: String, label: String, widthRatio: Double, heightRatio: Double,
        aspectRatio: Double?, orientation: Orientation = .landscape
    ) {
        self.id = id
        self.label = label
        self.widthRatio = widthRatio
        self.heightRatio = heightRatio
        self.aspectRatio = aspectRatio
        self.orientation = orientation
    }

    public var ratioText: String {
        if aspectRatio != nil {
            return "16:10"
        }
        let widthPercent = Int((widthRatio * 100).rounded())
        let heightPercent = Int((heightRatio * 100).rounded())
        if widthPercent == heightPercent {
            return "\(widthPercent)%"
        }
        return "\(widthPercent)x\(heightPercent)%"
    }
}

public enum WindowSizePresets {
    public static let compact = WindowSizePreset(
        id: "compact", label: "Compact", widthRatio: 0.42, heightRatio: 0.46, aspectRatio: nil)
    /// 2.19.2에서 목록에서 뺐다(Compact와 Standard 사이라 겹쳤다). 이미 저장된 "focus"는 계속 같은 크기로 연다.
    public static let focus = WindowSizePreset(
        id: "focus", label: "Focus", widthRatio: 0.55, heightRatio: 0.58, aspectRatio: nil)
    public static let standard = WindowSizePreset(
        id: "standard", label: "Standard", widthRatio: 0.66, heightRatio: 0.66,
        aspectRatio: Defaults.defaultWindowAspectRatio)
    public static let comfortable = WindowSizePreset(
        id: "comfortable", label: "Comfortable", widthRatio: 0.74, heightRatio: 0.76,
        aspectRatio: nil)
    public static let wide = WindowSizePreset(
        id: "wide", label: "Wide", widthRatio: 0.69, heightRatio: 0.59, aspectRatio: nil)
    public static let tall = WindowSizePreset(
        id: "tall", label: "Tall", widthRatio: 0.38, heightRatio: 0.80, aspectRatio: nil,
        orientation: .portrait)
    /// 채팅·메모·음악처럼 좁고 긴 창.
    public static let sidebar = WindowSizePreset(
        id: "sidebar", label: "Sidebar", widthRatio: 0.28, heightRatio: 0.80, aspectRatio: nil,
        orientation: .portrait)
    /// PDF·문서·세로로 읽는 웹 페이지.
    public static let document = WindowSizePreset(
        id: "document", label: "Document", widthRatio: 0.46, heightRatio: 0.90, aspectRatio: nil,
        orientation: .portrait)
    /// 화면 반쪽 너비에 높이를 꽉 채운다.
    public static let half = WindowSizePreset(
        id: "half", label: "Half", widthRatio: 0.50, heightRatio: 1.0, aspectRatio: nil,
        orientation: .portrait)
    public static let workspace = WindowSizePreset(
        id: "workspace", label: "Workspace", widthRatio: 0.86, heightRatio: 0.86,
        aspectRatio: nil)
    /// 높이는 보이는 영역(메뉴 막대·Dock 제외)을 꽉 채운다. 위아래 여백 없이 쓰라는 프리셋이다.
    public static let max = WindowSizePreset(
        id: "max", label: "Max", widthRatio: 0.94, heightRatio: 1.0, aspectRatio: nil)

    /// 설정창에서 고를 수 있는 프리셋. 가로형 다음 세로형 순서다.
    public static let all = [
        compact, standard, comfortable, wide, workspace, max,
        sidebar, tall, document, half,
    ]

    /// 목록에서는 뺐지만 저장된 값으로는 계속 읽는 프리셋.
    public static let retired = [focus]

    public static func presets(for orientation: WindowSizePreset.Orientation) -> [WindowSizePreset]
    {
        all.filter { $0.orientation == orientation }
    }

    public static func preset(withID id: String?) -> WindowSizePreset? {
        guard let id else { return nil }
        return (all + retired).first { $0.id == id }
    }
}

public struct InitialWindowSizeRecommendation: Equatable {
    public let widthRatio: Double
    public let heightRatio: Double
    public let aspectRatio: Double?
    public let sizePresetID: String?
}

public enum InitialWindowSizeRecommendations {
    public static func recommendation(for type: LaunchType) -> InitialWindowSizeRecommendation {
        switch type {
        case .url:
            return InitialWindowSizeRecommendation(
                widthRatio: 0.66, heightRatio: 0.66,
                aspectRatio: Defaults.defaultWindowAspectRatio,
                sizePresetID: WindowSizePresets.standard.id)
        case .app:
            return InitialWindowSizeRecommendation(
                widthRatio: 0.74, heightRatio: 0.76, aspectRatio: nil,
                sizePresetID: WindowSizePresets.comfortable.id)
        case .finder:
            return InitialWindowSizeRecommendation(
                widthRatio: 0.42, heightRatio: 0.46, aspectRatio: nil,
                sizePresetID: WindowSizePresets.compact.id)
        }
    }
}

public struct DisplaySizeOverride: Codable, Equatable {
    public var displayName: String?
    public var displayIdentifier: String?
    public var windowSizePreset: String?
    public var width: Int
    public var height: Int

    public init(
        displayName: String? = nil, displayIdentifier: String? = nil,
        windowSizePreset: String? = nil, width: Int, height: Int
    ) {
        self.displayName = displayName
        self.displayIdentifier = displayIdentifier
        self.windowSizePreset = windowSizePreset
        self.width = width
        self.height = height
    }
}

public struct Site: Codable, Equatable, Identifiable {
    /// 세션 한정 안정 식별자. 인코딩/디코딩·동등성 비교에서 제외되며,
    /// SwiftUI가 재정렬·이동 후에도 편집 뷰를 올바른 사이트에 고정하는 데 쓴다.
    public let id = UUID()
    public var name: String
    public var url: String
    public var width: Int
    public var height: Int
    public var displayName: String?
    /// 대상 디스플레이의 안정적 고유 ID (CGDisplay UUID 문자열).
    /// displayName과 함께 저장하며, 매칭은 이 값을 우선한다. 동일 모델 외장 모니터가
    /// 여러 대여도 물리 디스플레이별로 다른 값이라 정확히 구분된다. nil이면(구버전 config
    /// 또는 Follow Cursor) displayName으로 폴백한다.
    public var displayIdentifier: String?
    public var windowSizePreset: String?
    public var displaySizeOverrides: [DisplaySizeOverride]
    public var launchType: LaunchType
    public var reuseExistingWindow: Bool
    public var appPath: String?
    public var folderPath: String?
    public var shortcut: String?  // 예: "T", "G" → ⌥T, ⌥G로 실행. nil이면 단축키 없음.

    public init(
        name: String, url: String, width: Int, height: Int,
        displayName: String? = nil, displayIdentifier: String? = nil,
        windowSizePreset: String? = nil,
        displaySizeOverrides: [DisplaySizeOverride] = [],
        launchType: LaunchType = .url, reuseExistingWindow: Bool = false,
        appPath: String? = nil, folderPath: String? = nil,
        shortcut: String? = nil
    ) {
        self.name = name
        self.url = url
        self.width = width
        self.height = height
        self.displayName = displayName
        self.displayIdentifier = displayIdentifier
        self.windowSizePreset = windowSizePreset
        self.displaySizeOverrides = displaySizeOverrides
        self.launchType = launchType
        self.reuseExistingWindow = reuseExistingWindow
        self.appPath = appPath
        self.folderPath = folderPath
        self.shortcut = shortcut
    }

    private enum CodingKeys: String, CodingKey {
        case name, url, width, height, x, y, displayName, displayIdentifier
        case windowSizePreset, displaySizeOverrides, launchType
        case reuseExistingWindow, appPath, folderPath, shortcut, hotkey
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decode(String.self, forKey: .name)
        url = try container.decode(String.self, forKey: .url)
        width = try container.decode(Int.self, forKey: .width)
        height = try container.decode(Int.self, forKey: .height)
        // x, y는 기존 JSON 호환을 위해 decode만 하고 무시 (항상 화면 중앙 배치)
        _ = try container.decodeIfPresent(Int.self, forKey: .x)
        _ = try container.decodeIfPresent(Int.self, forKey: .y)
        displayName = try container.decodeIfPresent(String.self, forKey: .displayName)
        displayIdentifier = try container.decodeIfPresent(String.self, forKey: .displayIdentifier)
        windowSizePreset = try container.decodeIfPresent(String.self, forKey: .windowSizePreset)
        displaySizeOverrides =
            try container.decodeIfPresent(
                [DisplaySizeOverride].self, forKey: .displaySizeOverrides) ?? []
        launchType = try container.decodeIfPresent(LaunchType.self, forKey: .launchType) ?? .url
        reuseExistingWindow =
            try container.decodeIfPresent(Bool.self, forKey: .reuseExistingWindow) ?? false
        appPath = try container.decodeIfPresent(String.self, forKey: .appPath)
        folderPath = try container.decodeIfPresent(String.self, forKey: .folderPath)
        // "shortcut" 우선, 없으면 "hotkey"에서 마이그레이션
        shortcut =
            try container.decodeIfPresent(String.self, forKey: .shortcut)
            ?? container.decodeIfPresent(String.self, forKey: .hotkey)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(url, forKey: .url)
        try container.encode(width, forKey: .width)
        try container.encode(height, forKey: .height)
        // x, y는 더 이상 저장하지 않음 (항상 화면 중앙 배치)
        try container.encodeIfPresent(displayName, forKey: .displayName)
        try container.encodeIfPresent(displayIdentifier, forKey: .displayIdentifier)
        try container.encodeIfPresent(windowSizePreset, forKey: .windowSizePreset)
        if !displaySizeOverrides.isEmpty {
            try container.encode(displaySizeOverrides, forKey: .displaySizeOverrides)
        }
        try container.encode(launchType, forKey: .launchType)
        try container.encode(reuseExistingWindow, forKey: .reuseExistingWindow)
        try container.encodeIfPresent(appPath, forKey: .appPath)
        try container.encodeIfPresent(folderPath, forKey: .folderPath)
        try container.encodeIfPresent(shortcut, forKey: .shortcut)
        // hotkey는 encode하지 않음 (마이그레이션 완료)
    }

    /// id는 세션 한정 식별자이므로 값 동등성 비교에서 제외한다.
    /// (hasChanges 판정·round-trip 테스트가 값 기준으로 동작해야 함)
    public static func == (lhs: Site, rhs: Site) -> Bool {
        lhs.name == rhs.name && lhs.url == rhs.url && lhs.width == rhs.width
            && lhs.height == rhs.height && lhs.displayName == rhs.displayName
            && lhs.displayIdentifier == rhs.displayIdentifier
            && lhs.windowSizePreset == rhs.windowSizePreset
            && lhs.displaySizeOverrides == rhs.displaySizeOverrides
            && lhs.launchType == rhs.launchType
            && lhs.reuseExistingWindow == rhs.reuseExistingWindow
            && lhs.appPath == rhs.appPath
            && lhs.folderPath == rhs.folderPath
            && lhs.shortcut == rhs.shortcut
    }
}

/// 상태바 아이콘 선택지. rawValue가 config JSON에 저장된다. 선언 순서가 설정 화면 버튼 순서다.
/// 예전 "default"(StatusBarIcon.png) 아이콘은 없앴고, 저장된 값은 디코딩할 때 물범이 된다.
public enum StatusBarIconChoice: String, Codable, CaseIterable {
    /// 픽셀 물범 Chap 선 그림 (`ChapMascot.menuBarOutline`). 기본값.
    case seal = "seal"
    /// SF Symbols bolt.fill 아이콘.
    case lightning = "lightning"
}

/// 노치 런처 패널의 시각 스타일.
public enum NotchPanelStyle: String, Codable, CaseIterable {
    /// 사용자가 색상·불투명도를 고르는 커스텀 도크.
    case custom = "custom"
    /// 콘텐츠 박스가 Apple Liquid Glass 재질인 도크 (macOS 26+).
    /// 그 이하 버전에서는 Custom의 기본 검정과 동일하게 렌더링된다.
    case glass = "glass"

    /// 저장된 raw 값의 관용 마이그레이션. 과거 black/iceberg는 Custom으로 합친다.
    static func fromPersistedRawValue(_ rawValue: String) -> NotchPanelStyle? {
        switch rawValue {
        case "custom", "black", "iceberg": return .custom
        case "glass": return .glass
        default: return nil
        }
    }
}

/// Liquid Glass 노치 패널의 appearance 선택.
public enum NotchGlassAppearance: String, Codable, CaseIterable {
    /// macOS 시스템 Light/Dark 설정을 자동으로 따른다.
    case system = "system"
    /// 노치 Glass 패널만 Aqua(Light) appearance로 강제한다.
    case light = "light"
    /// 노치 Glass 패널만 Dark Aqua appearance로 강제한다.
    case dark = "dark"
}

/// 노치 빛(Keep Awake·Timer를 켤 때 노치 둘레, 파일을 노치로 끌 때 도커 테두리)의 색.
public enum NotchGlowPalette: String, Codable, CaseIterable {
    /// 파랑·보라·분홍·산호·주황이 흐르는 여러 색(Apple Intelligence 테두리 느낌).
    case colorful = "colorful"
    /// Chap 파랑을 중심으로 하늘색·남색·보라가 흐르는 색.
    case chap = "chap"

    /// 테두리를 따라 이어지는 색(0xRRGGBB). 비슷한 색끼리 이웃하게 둔다. 처음과 끝은 고리로 이어진다.
    public var colors: [UInt32] {
        switch self {
        case .colorful:
            return [0x8D9FFF, 0xAA6EEE, 0xBC82F3, 0xC686FF, 0xF5B9EA, 0xFF6778, 0xFFBA71]
        case .chap:
            return [0x9FD4FF, 0x6FA8FF, 0x3664FF, 0x4B4FE0, 0x7A6BF2, 0x89A3FF]
        }
    }

    /// 설정창에 보이는 이름.
    public var title: String {
        switch self {
        case .colorful: return "Colorful"
        case .chap: return "Chap Blue"
        }
    }
}

/// Apple 공식 Liquid Glass 재질 변형. 연속 강도 값은 제공되지 않는다.
public enum NotchGlassMaterial: String, Codable, CaseIterable {
    /// 더 투명해 뒤 콘텐츠를 많이 드러내는 Glass.clear.
    case clear = "clear"
    /// 대비가 더 강한 표준 Glass.regular.
    case regular = "regular"
}

/// 노치 패널의 한 칸에 배치할 수 있는 위젯.
public enum NotchWidget: String, Codable, CaseIterable {
    /// 아이콘 칸: 등록한 앱의 아이콘 격자(Apps).
    /// 둘 다 아이콘 타일이라 한 칸에 같은 모양으로 들어간다.
    case apps = "apps"
    /// 스크린샷 선반: 스크린샷 폴더의 최신 이미지를 모아 보여준다.
    case screenshots = "screenshots"
    /// 다운로드 선반: ~/Downloads의 최근 파일을 모아 보여준다.
    case downloads = "downloads"
    /// Keep Awake 칸: 다이얼 하나로 Keep Awake 세션(1~12시간)이나 타이머(5~60분)를 켜고 끈다.
    case awake = "awake"
    /// Chap Drop: 떨어뜨린 파일을 보관함에 모아 보여준다.
    case drop = "drop"
    /// 할 일 목록: Chap 안에만 저장하는 짧은 체크리스트(`TodoStore`).
    case todo = "todo"
    /// 목록 칸: Sites·Finder 목록을 제목 줄 탭으로 바꿔 본다. Apps(아이콘)는 `apps` 칸이다.
    case launchers = "launchers"
    /// 빈 칸.
    case none = "none"

    /// 위젯이 담당하는 launch type. 런처 위젯이 아니면 nil.
    public var launchType: LaunchType? {
        switch self {
        case .apps: return .app
        case .screenshots, .downloads, .awake, .drop, .todo, .launchers, .none:
            return nil
        }
    }

    /// 칸 위젯이었던 Mirror의 저장 문자열. Mirror는 이제 Drop 줄의 아이콘이라 칸에서 뺀다.
    public static let formerMirrorRawValue = "mirror"
    /// 칸 위젯이었던 Quick Note의 저장 문자열. Quick Note는 이제 상단 띠의 아이콘이다.
    public static let formerNoteRawValue = "note"
    /// 칸 위젯이었던 Timer의 저장 문자열(2.14). Timer는 이제 Keep Awake 칸 다이얼의 모드다.
    public static let formerTimerRawValue = "timer"
    /// 따로 있던 Sites·Finder 칸의 저장 문자열(2.15). 이제 Launchers 칸의 탭이다.
    public static let formerListRawValues: Set<String> = ["sites", "folders"]
    /// 따로 있던 Workspaces 칸(뒤에 Layouts, 2.23에서 없앰)의 저장 문자열(2.15). 읽으면 Apps 칸으로 옮긴다.
    public static let formerWorkspacesRawValue = "workspaces"
    /// 칸 위젯이었던 System(2.25)의 저장 문자열. 이제 도커 아래 한 줄(`Config.notchSystemBar`)이라
    /// 칸에서 빼고 그 자리는 빈 칸으로 둔다(다른 칸 자리는 그대로).
    public static let formerSystemRawValue = "system"

    /// 2.1에서 제거된 Scripts 위젯의 저장 문자열. 마이그레이션 판별에만 쓴다.
    public static let removedScriptsRawValue = "scripts"

    /// 노치 패널의 고정 칸 수. 선반 2칸 + 위젯 4칸(Launchers·Apps·Keep Awake·To-do). 비운 칸의 위젯은
    /// 설정 Slots의 Add 줄에 남는다.
    public static let slotCount = 6

    /// 앞쪽 선반 전용 칸 수. 선반(Screenshots·Downloads)은 접으면 검정 띠 **왼쪽** 아이콘이 되므로,
    /// 펼쳐지는 자리도 늘 맨 왼쪽이어야 아이콘과 칸이 같은 쪽에 있다.
    public static let shelfSlotCount = 2

    /// 파일 선반 위젯인지. 선반은 앞쪽 선반 칸에만 놓을 수 있다.
    public var isShelf: Bool { self == .screenshots || self == .downloads }

    /// 선반 칸의 고정 주인: 1번 칸 Screenshots, 2번 칸 Downloads. 설정창에서는 켜고 끄기만 한다.
    public static let shelfSlots: [NotchWidget] = [.screenshots, .downloads]

    /// `index` 칸에 이 위젯을 놓을 수 있는지. 빈 칸은 어디든 된다. 선반은 자기 고정 칸에만 놓인다.
    public func fits(slot index: Int) -> Bool {
        guard self != .none else { return true }
        if isShelf { return NotchWidget.shelfSlots.firstIndex(of: self) == index }
        return index >= NotchWidget.shelfSlotCount
    }

    /// 처음 받은 사람의 배치: 선반 둘(Screenshots·Downloads) 다음 Apps · To-do · Keep Awake · Launchers.
    public static let defaultSlots: [NotchWidget] = normalizedSlots([
        .screenshots, .downloads, .apps, .todo, .awake, .launchers,
    ])

    /// 저장된 칸 이름을 지금 위젯으로 옮긴다. 합쳐진 칸은 처음 나온 하나만 새 칸이 되고, 나머지는
    /// 빈 칸으로 남겨 다른 칸 자리를 옮기지 않는다. 모르는 이름과 띠 아이콘이 된 칸은 뺀다.
    /// - 2.1 Scripts → Screenshots(이미 있으면 빈 칸)
    /// - 2.14 Timer → Focus(이미 있으면 빈 칸)
    /// - 2.15 Sites·Finder → Launchers, Workspaces → Apps(이미 있으면 빈 칸)
    public static func migratedSlots(fromRaw rawWidgets: [String]) -> [NotchWidget] {
        var taken = Set(rawWidgets.compactMap(NotchWidget.init(rawValue:)))
        func merged(into widget: NotchWidget) -> NotchWidget {
            if taken.contains(widget) { return .none }
            taken.insert(widget)
            return widget
        }
        return rawWidgets.compactMap { raw -> NotchWidget? in
            switch raw {
            case removedScriptsRawValue: return merged(into: .screenshots)
            case formerTimerRawValue: return merged(into: .awake)
            case formerWorkspacesRawValue: return merged(into: .apps)
            // System 칸은 도커 아래 한 줄이 됐다. 칸은 비워 다른 칸이 옮겨 가지 않게 한다.
            case formerSystemRawValue: return NotchWidget.none
            case _ where formerListRawValues.contains(raw): return merged(into: .launchers)
            // Mirror·Quick Note 칸은 빼고 뒤 위젯을 한 칸씩 당긴다(띠 아이콘으로 옮겨졌다).
            case formerMirrorRawValue, formerNoteRawValue: return nil
            default: return NotchWidget(rawValue: raw)
            }
        }
    }

    /// 임의 길이 입력을 정확히 `slotCount`칸으로 정규화한다.
    /// - 중복 위젯은 첫 번째만 남긴다.
    /// - 선반은 자기 고정 칸(`shelfSlots`)에 두고, 나머지 위젯은 뒤쪽 칸에 순서(빈 칸 포함)를
    ///   지켜 둔다. 뒤쪽 칸이 모자라면 빈 칸부터 줄여 위젯을 잃지 않는다(2.1의 12칸 배치, 2.7 이전 자유 배치도
    ///   선반만 앞으로 옮기고 나머지 순서는 그대로다).
    public static func normalizedSlots(_ widgets: [NotchWidget]) -> [NotchWidget] {
        var seen: Set<NotchWidget> = []
        let unique = widgets.filter { widget in
            widget == .none || seen.insert(widget).inserted
        }
        // 선반은 자기 고정 칸(1번 Screenshots, 2번 Downloads)에, 어디에 있었든 있으면 켜진 채로 둔다.
        let shelfSlots = shelfSlots.map { unique.contains($0) ? $0 : NotchWidget.none }
        // 이미 규칙을 지킨 배치는 뒤쪽 칸의 빈 칸 위치까지 그대로 둔다.
        let rest: [NotchWidget]
        if unique.prefix(shelfSlotCount).allSatisfy({ $0 == .none || $0.isShelf }),
            !unique.dropFirst(shelfSlotCount).contains(where: \.isShelf)
        {
            rest = Array(unique.dropFirst(shelfSlotCount))
        } else {
            rest = unique.filter { !$0.isShelf }
        }

        let freeCount = slotCount - shelfSlotCount
        var free = rest
        // 넘치면 끝의 빈 칸부터, 그래도 넘치면 남은 빈 칸을 빼서 위젯을 앞으로 당긴다.
        while free.count > freeCount, let last = free.lastIndex(of: .none) {
            free.remove(at: last)
        }
        free = Array(free.prefix(freeCount))
        free += Array(repeating: .none, count: freeCount - free.count)
        return shelfSlots + free
    }
}

public struct Config: Codable {
    public var showGuideWindow: Bool
    public var launchAtLogin: Bool
    public var optionShortcutsEnabled: Bool
    public var statusBarIcon: StatusBarIconChoice
    /// 메뉴 막대 물범이 CPU 사용량에 따라 꼬리를 흔들지(RunCat처럼). 물범 아이콘일 때만 쓴다. 누락 시 false.
    public var statusBarSealCPU: Bool
    /// 앱 대표 색(버튼·선택·노치 아이콘·Keep Awake). 누락·알 수 없는 값이면 지금까지의 블루.
    public var accentColor: AccentColorChoice
    /// 상태바 메뉴에서 숨길 launch type 섹션. 숨겨도 ⌥ 단축키는 계속 동작한다.
    public var hiddenMenuLaunchTypes: Set<LaunchType>
    /// 노치 런처 표시 여부. 상태바 NSMenu는 이 값과 무관하게 항상 유지된다.
    public var notchLauncherEnabled: Bool
    /// 노치 패널의 시각 스타일.
    public var notchPanelStyle: NotchPanelStyle
    /// Liquid Glass 패널의 System/Light/Dark appearance.
    public var notchGlassAppearance: NotchGlassAppearance
    /// Liquid Glass의 Clear/Regular 재질 변형.
    public var notchGlassMaterial: NotchGlassMaterial
    /// 노치 패널 본체의 하단 불투명도 (0.2~1.0). 상단은 항상 완전 검정이다.
    public var notchPanelOpacity: Double
    /// 노치 패널 콘텐츠 박스(노치 하단 경계 아래)의 배경색. "#RRGGBB".
    /// 상단바 구간은 노치 연장이라 항상 검정으로 유지된다.
    public var notchPanelColorHex: String
    /// 노치 패널 6칸에 배치된 위젯. 항상 정확히 `NotchWidget.slotCount`개다.
    /// 노치 Drop 줄 오른쪽 끝의 Mirror 아이콘 표시 여부. 카메라는 누를 때만 켠다.
    public var notchMirrorEnabled: Bool
    /// 상단 띠 Quick Note 아이콘 표시 여부. 누르면 메모가 띠 아래로 펼쳐진다.
    public var notchQuickNoteEnabled: Bool
    /// 노치 띠 Cover Screens 아이콘 표시 여부. 누르면 가림막을 친다. 누락 시 true.
    /// 2.10.1까지는 `notchLightsOutEnabled`로 저장했다(읽을 때 옮긴다).
    public var notchCoverScreensEnabled: Bool
    /// 노치 빛을 켤지. Keep Awake·Timer를 켤 때 노치 둘레, 파일을 노치로 끌 때 도커 테두리가 빛난다. 누락 시 true.
    public var notchGlowEnabled: Bool
    /// 노치 빛의 색. 누락·알 수 없는 값이면 여러 색.
    public var notchGlowPalette: NotchGlowPalette
    /// 노치에 놓인 선반에 새 스크린샷·다운로드가 들어오면 노치를 한 번 빛낼지(Chap Drop 제외). 누락 시 true.
    public var notchGlowArrivals: Bool
    /// 런처 창이 제자리에 맞춰지면 노치를 짧게 빛낼지. 누락 시 true.
    public var notchGlowSnaps: Bool
    /// 매시 정각에 노치를 한 번 빛낼지. 새로 생긴 동작이라 누락 시 false(켜는 사람만).
    public var notchGlowHourly: Bool
    /// Quick Note 창을 여는 ⌥ 키(한 글자, 대문자). nil이면 끔. 키가 없던 설정은 기본 ⌥N.
    /// 디스크에는 끔을 ""로 적어 '키 없음(기본값)'과 구분한다.
    public var notchQuickNoteShortcut: String?
    /// Cover Screens를 켜는 ⌥ 키(한 글자 대문자). nil이면 끔. 키가 없던 설정은 기본 ⌥L.
    /// 디스크에는 끔을 ""로 적어 '키 없음(기본값)'과 구분한다. 2.10.1까지는 `lightsOutShortcut`.
    /// 걷는 법은 ⌥ 한 번이라 설정할 키가 없다(예전 `lightsOutUnlockKey`는 읽지 않고 버린다).
    public var coverScreensShortcut: String?
    /// Center Window(맨 앞 창을 가운데로)를 부르는 ⌥ 키(한 글자). nil이면 끔. 키가 없던 설정은 기본 ⌥/.
    /// 디스크에는 끔을 ""로 적는다.
    public var centerWindowShortcut: String?
    /// 가림막 시계 아래에 보이는 사용자 문구. nil이면 없음. `CoverScreensPolicy.cleanedMessage`로 정리한다.
    public var coverScreensMessage: String?
    public var notchWidgets: [NotchWidget]
    /// 도커 맨 아래 얇은 한 줄에 CPU·메모리 사용률을 보여 줄지(Settings → Notch → CPU & Memory). 누락 시 true.
    public var notchSystemBar: Bool
    /// 어깨 아이콘으로 접어 둔 위젯(Screenshots·Downloads). 노치에서 접고 펴며, 이 Mac의
    /// 표시 선택이라 설정창 저장·가져오기가 바꾸지 않는다. `NotchShoulderPolicy.normalized`로 정리한다.
    /// 처음에는 두 선반 모두 접힌 채 시작한다(`defaultCollapsedWidgets`).
    public var notchCollapsedWidgets: [NotchWidget] = Config.defaultCollapsedWidgets
    /// 처음 받은 사람의 접힌 선반: Screenshots·Downloads 둘 다. 노치를 열면 띠 왼쪽 아이콘으로 보이고,
    /// 최근 다운로드(10분 이내)가 있으면 Downloads는 저절로 펼쳐진다.
    public static let defaultCollapsedWidgets: [NotchWidget] = [.screenshots, .downloads]
    public var sites: [Site]

    /// 디코딩 중 걸러낸 Shell 항목 이름 (2.1 마이그레이션). 저장하지 않는다.
    public var removedShellSiteNames: [String] = []
    /// 디코딩 중 Scripts 노치 칸을 바꿨는지 (2.1 마이그레이션). 저장하지 않는다.
    public var didMigrateScriptsWidget = false

    /// 제거된 Shell 기능 흔적 때문에 파일을 다시 써야 하는지.
    public var needsShellRemovalMigration: Bool {
        !removedShellSiteNames.isEmpty || didMigrateScriptsWidget
    }

    /// 패널 불투명도의 허용 범위. 하한은 텍스트 가독성 하한선이다.
    public static let notchPanelOpacityRange: ClosedRange<Double> = 0.2...1.0
    public static let notchPanelOpacityDefault: Double = 0.6
    public static let notchPanelColorHexDefault = "#000000"

    /// "#RRGGBB" 형식 검증. 형식이 어긋나면 nil.
    /// "#RRGGBB"를 0...1 범위의 sRGB 성분으로 푼다. 형식이 어긋나면 nil.
    public static func notchPanelColorComponents(_ raw: String?) -> (
        red: Double, green: Double, blue: Double
    )? {
        guard let valid = validNotchPanelColorHex(raw),
            let value = UInt32(valid.dropFirst(), radix: 16)
        else { return nil }
        return (
            Double((value >> 16) & 0xFF) / 255, Double((value >> 8) & 0xFF) / 255,
            Double(value & 0xFF) / 255
        )
    }

    public static func validNotchPanelColorHex(_ raw: String?) -> String? {
        guard let raw, raw.count == 7, raw.hasPrefix("#"),
            raw.dropFirst().allSatisfy({ $0.isHexDigit })
        else { return nil }
        return raw.uppercased()
    }

    private enum CodingKeys: String, CodingKey {
        case showGuideWindow, showGhostWindow, launchAtLogin, optionShortcutsEnabled
        case statusBarIcon, statusBarSealCPU, accentColor, hiddenMenuLaunchTypes,
            notchLauncherEnabled, notchPanelStyle
        case notchGlassAppearance, notchGlassMaterial
        case notchPanelOpacity, notchPanelColorHex, notchWidgets, notchSystemBar, notchMirrorEnabled
        case notchQuickNoteEnabled, notchQuickNoteShortcut, notchCollapsedWidgets
        case notchCoverScreensEnabled, coverScreensShortcut, coverScreensMessage
        case centerWindowShortcut
        case notchGlowEnabled, notchGlowPalette, notchGlowArrivals, notchGlowSnaps, notchGlowHourly
        case sites
    }

    /// 2.10.1까지의 이름. 읽기만 하고 다시 쓰지 않는다.
    private enum LegacyCodingKeys: String, CodingKey {
        case notchLightsOutEnabled, lightsOutShortcut
    }

    public init(
        showGuideWindow: Bool = true,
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
        sites: [Site]
    ) {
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
        self.notchPanelColorHex =
            Config.validNotchPanelColorHex(notchPanelColorHex)
            ?? Config.notchPanelColorHexDefault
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
        self.notchWidgets = NotchWidget.normalizedSlots(notchWidgets)
        self.notchSystemBar = notchSystemBar
        self.sites = sites
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // "showGuideWindow" 우선, 없으면 "showGhostWindow"에서 마이그레이션
        showGuideWindow =
            try container.decodeIfPresent(Bool.self, forKey: .showGuideWindow)
            ?? container.decodeIfPresent(Bool.self, forKey: .showGhostWindow) ?? true
        launchAtLogin = try container.decodeIfPresent(Bool.self, forKey: .launchAtLogin) ?? false
        optionShortcutsEnabled =
            try container.decodeIfPresent(Bool.self, forKey: .optionShortcutsEnabled) ?? true
        // 알 수 없는 아이콘(새 버전에서 추가된 값)은 기본 아이콘(물범)으로 취급한다. 한 값 때문에 설정 전체를
        // 못 읽으면 안 된다(2.6.0이 2.7.0의 "seal"을 못 읽어 설정이 초기화된 사고).
        // 없앤 "default"(StatusBarIcon.png)도 여기서 물범이 된다.
        statusBarIcon =
            (try? container.decodeIfPresent(String.self, forKey: .statusBarIcon))
            .flatMap { $0 }.flatMap(StatusBarIconChoice.init(rawValue:)) ?? .seal
        statusBarSealCPU =
            (try? container.decodeIfPresent(Bool.self, forKey: .statusBarSealCPU)) ?? false
        // 새 색이 생긴 뒤 옛 버전이 읽어도 설정 전체를 잃지 않도록 알 수 없는 값은 기본 블루로 둔다.
        accentColor =
            (try? container.decodeIfPresent(String.self, forKey: .accentColor))
            .flatMap { $0 }.flatMap(AccentColorChoice.init(rawValue:)) ?? .default
        // 키 누락은 빈 집합, 알 수 없는 타입 문자열은 무시한다 (관용 디코딩).
        hiddenMenuLaunchTypes = Set(
            (try container.decodeIfPresent([String].self, forKey: .hiddenMenuLaunchTypes)
                ?? [])
                .compactMap(LaunchType.init(rawValue:)))
        // 값 타입이 어긋나도 설정 전체를 버리지 않고 off로 취급한다 (관용 디코딩).
        notchLauncherEnabled =
            (try? container.decodeIfPresent(Bool.self, forKey: .notchLauncherEnabled)) ?? false
        // 알 수 없는 스타일 문자열은 기본 스타일로 취급한다 (관용 디코딩).
        notchPanelStyle =
            (try? container.decodeIfPresent(String.self, forKey: .notchPanelStyle))
            .flatMap(NotchPanelStyle.fromPersistedRawValue) ?? .custom
        // 알 수 없는 appearance는 시스템 추적으로 취급한다 (관용 디코딩).
        notchGlassAppearance =
            (try? container.decodeIfPresent(String.self, forKey: .notchGlassAppearance))
            .flatMap(NotchGlassAppearance.init(rawValue:)) ?? .system
        // 키가 없거나 알 수 없는 재질은 대비가 높은 Regular로 취급한다 (관용 디코딩).
        // 이미 저장된 사용자 선택은 그대로 둔다.
        notchGlassMaterial =
            (try? container.decodeIfPresent(String.self, forKey: .notchGlassMaterial))
            .flatMap(NotchGlassMaterial.init(rawValue:)) ?? .regular
        // 범위 밖 값은 클램프, 타입이 어긋나면 기본값으로 취급한다 (관용 디코딩).
        let rawOpacity =
            (try? container.decodeIfPresent(Double.self, forKey: .notchPanelOpacity))
            .flatMap { $0 } ?? Config.notchPanelOpacityDefault
        notchPanelOpacity = min(
            max(rawOpacity, Config.notchPanelOpacityRange.lowerBound),
            Config.notchPanelOpacityRange.upperBound)
        // 형식이 어긋난 색은 기본 검정으로 취급한다 (관용 디코딩).
        notchPanelColorHex =
            Config.validNotchPanelColorHex(
                try? container.decodeIfPresent(String.self, forKey: .notchPanelColorHex)
                    .flatMap { $0 })
            ?? Config.notchPanelColorHexDefault
        // 키가 없으면 켠다. 카메라는 사용자가 아이콘을 누를 때만 켜진다.
        notchMirrorEnabled =
            (try? container.decodeIfPresent(Bool.self, forKey: .notchMirrorEnabled)) ?? true
        notchQuickNoteEnabled =
            (try? container.decodeIfPresent(Bool.self, forKey: .notchQuickNoteEnabled)) ?? true
        // 새 이름이 없으면 2.10.1까지의 이름에서 옮긴다.
        let legacy = try decoder.container(keyedBy: LegacyCodingKeys.self)
        notchCoverScreensEnabled =
            (try? container.decodeIfPresent(Bool.self, forKey: .notchCoverScreensEnabled))
            ?? (try? legacy.decodeIfPresent(Bool.self, forKey: .notchLightsOutEnabled)) ?? true
        notchGlowEnabled =
            (try? container.decodeIfPresent(Bool.self, forKey: .notchGlowEnabled)) ?? true
        notchGlowPalette =
            (try? container.decodeIfPresent(String.self, forKey: .notchGlowPalette))
            .flatMap { $0 }.flatMap(NotchGlowPalette.init(rawValue:)) ?? .colorful
        notchGlowArrivals =
            (try? container.decodeIfPresent(Bool.self, forKey: .notchGlowArrivals)) ?? true
        notchGlowSnaps =
            (try? container.decodeIfPresent(Bool.self, forKey: .notchGlowSnaps)) ?? true
        notchGlowHourly =
            (try? container.decodeIfPresent(Bool.self, forKey: .notchGlowHourly)) ?? false
        // 키가 없으면(이전 버전 설정) 기본 ⌥N, ""이면 끔.
        if let stored = try? container.decodeIfPresent(String.self, forKey: .notchQuickNoteShortcut)
        {
            notchQuickNoteShortcut = QuickNoteShortcutPolicy.normalized(stored)
        } else {
            notchQuickNoteShortcut = QuickNoteShortcutPolicy.defaultKey
        }
        // 키가 없거나 알 수 없는 값이면 Esc로 둔다. 해제할 길은 늘 있어야 한다.
        // 키가 없으면(이전 버전 설정) 기본 ⌥L, ""이면 끔.
        if let stored =
            (try? container.decodeIfPresent(String.self, forKey: .coverScreensShortcut))
            ?? (try? legacy.decodeIfPresent(String.self, forKey: .lightsOutShortcut))
        {
            coverScreensShortcut = QuickNoteShortcutPolicy.normalized(stored)
        } else {
            coverScreensShortcut = CoverScreensPolicy.defaultShortcut
        }
        // 키가 없으면(이전 버전 설정) 기본 ⌥/, ""이면 끔.
        if let stored = try? container.decodeIfPresent(String.self, forKey: .centerWindowShortcut) {
            centerWindowShortcut = QuickNoteShortcutPolicy.normalized(stored)
        } else {
            centerWindowShortcut = CenterWindowPolicy.defaultKey
        }
        coverScreensMessage = CoverScreensPolicy.cleanedMessage(
            try? container.decodeIfPresent(String.self, forKey: .coverScreensMessage))
        // 알 수 없는 위젯 이름은 버리고 항상 6칸으로 정규화한다 (관용 디코딩).
        if let rawWidgets = (try? container.decodeIfPresent([String].self, forKey: .notchWidgets))
            .flatMap({ $0 })
        {
            // 2.1에서 제거된 "scripts" 칸은 Screenshots(이미 배치돼 있으면 빈 칸)로 바꾼다.
            didMigrateScriptsWidget = rawWidgets.contains(NotchWidget.removedScriptsRawValue)
            // 합쳐지거나 없어진 칸(Scripts·Timer·Sites·Finder·Layouts 등)을 지금 위젯으로 옮긴다.
            let knownWidgets = NotchWidget.migratedSlots(fromRaw: rawWidgets)
            // 미래 버전 위젯만 들어 있으면 전부 삭제해 빈 패널을 만들지 않고
            // 현재 버전의 안전한 기본 슬롯으로 폴백한다.
            notchWidgets =
                knownWidgets.isEmpty && !rawWidgets.isEmpty
                ? NotchWidget.defaultSlots
                : NotchWidget.normalizedSlots(knownWidgets)
        } else {
            notchWidgets = NotchWidget.defaultSlots
        }
        notchSystemBar =
            (try? container.decodeIfPresent(Bool.self, forKey: .notchSystemBar)) ?? true
        // 접힌 위젯: 알 수 없는 값·접을 수 없는 위젯·중복은 버린다 (관용 디코딩).
        notchCollapsedWidgets = NotchShoulderPolicy.normalized(
            ((try? container.decodeIfPresent([String].self, forKey: .notchCollapsedWidgets))
                .flatMap { $0 }
                // 키가 없으면(새 설정·아주 예전 설정) 기본으로 둘 다 접는다. 빈 목록이 저장돼 있으면 그대로 펼친다.
                ?? Config.defaultCollapsedWidgets.map(\.rawValue))
                .compactMap(NotchWidget.init(rawValue:)))
        // Shell 항목은 2.1에서 제거됐다. 설정 전체를 버리지 않도록 걸러내고
        // 이름을 기록해 호출자가 백업·안내를 할 수 있게 한다.
        let entries = try container.decode([SiteEntry].self, forKey: .sites)
        sites = entries.compactMap(\.site)
        removedShellSiteNames = entries.compactMap(\.removedShellName)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(showGuideWindow, forKey: .showGuideWindow)
        try container.encode(launchAtLogin, forKey: .launchAtLogin)
        try container.encode(optionShortcutsEnabled, forKey: .optionShortcutsEnabled)
        try container.encode(statusBarIcon, forKey: .statusBarIcon)
        try container.encode(statusBarSealCPU, forKey: .statusBarSealCPU)
        try container.encode(accentColor, forKey: .accentColor)
        // Set 순서 비결정성이 config 파일 diff를 만들지 않도록 고정 순서로 encode.
        let hiddenOrdered = LaunchType.allCases
            .filter { hiddenMenuLaunchTypes.contains($0) }
            .map(\.rawValue)
        try container.encode(hiddenOrdered, forKey: .hiddenMenuLaunchTypes)
        try container.encode(notchLauncherEnabled, forKey: .notchLauncherEnabled)
        try container.encode(notchPanelStyle.rawValue, forKey: .notchPanelStyle)
        try container.encode(notchGlassAppearance.rawValue, forKey: .notchGlassAppearance)
        try container.encode(notchGlassMaterial.rawValue, forKey: .notchGlassMaterial)
        try container.encode(notchPanelOpacity, forKey: .notchPanelOpacity)
        try container.encode(notchPanelColorHex, forKey: .notchPanelColorHex)
        try container.encode(notchWidgets.map(\.rawValue), forKey: .notchWidgets)
        try container.encode(notchSystemBar, forKey: .notchSystemBar)
        try container.encode(notchMirrorEnabled, forKey: .notchMirrorEnabled)
        try container.encode(notchQuickNoteEnabled, forKey: .notchQuickNoteEnabled)
        try container.encode(notchCoverScreensEnabled, forKey: .notchCoverScreensEnabled)
        try container.encode(notchGlowEnabled, forKey: .notchGlowEnabled)
        try container.encode(notchGlowPalette.rawValue, forKey: .notchGlowPalette)
        try container.encode(notchGlowArrivals, forKey: .notchGlowArrivals)
        try container.encode(notchGlowSnaps, forKey: .notchGlowSnaps)
        try container.encode(notchGlowHourly, forKey: .notchGlowHourly)
        try container.encode(notchQuickNoteShortcut ?? "", forKey: .notchQuickNoteShortcut)
        try container.encode(coverScreensShortcut ?? "", forKey: .coverScreensShortcut)
        try container.encode(centerWindowShortcut ?? "", forKey: .centerWindowShortcut)
        try container.encodeIfPresent(coverScreensMessage, forKey: .coverScreensMessage)
        try container.encode(
            notchCollapsedWidgets.map(\.rawValue), forKey: .notchCollapsedWidgets)
        try container.encode(sites, forKey: .sites)
        // showGhostWindow는 encode하지 않음 (마이그레이션 완료)
    }

    public static let `default` = Config(sites: [
        Site(
            name: "Google", url: "https://www.google.com/", width: 600, height: 400),
        Site(
            name: "GitHub", url: "https://github.com/", width: Defaults.defaultWidth,
            height: Defaults.defaultHeight),
    ])
}

/// 설정의 `sites` 배열 원소. 제거된 Shell 항목을 디코딩 에러 없이 구분한다.
private enum SiteEntry: Decodable {
    case site(Site)
    case removedShell(name: String)

    private enum ProbeKeys: String, CodingKey { case name, launchType }

    init(from decoder: Decoder) throws {
        let probe = try decoder.container(keyedBy: ProbeKeys.self)
        let rawType = try? probe.decodeIfPresent(String.self, forKey: .launchType)
        if rawType == LaunchType.removedShellRawValue {
            self = .removedShell(
                name: (try? probe.decodeIfPresent(String.self, forKey: .name)) ?? "Untitled")
        } else {
            self = .site(try Site(from: decoder))
        }
    }

    var site: Site? {
        if case .site(let site) = self { return site }
        return nil
    }

    var removedShellName: String? {
        if case .removedShell(let name) = self { return name }
        return nil
    }
}

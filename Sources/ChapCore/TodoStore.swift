import Foundation

/// 노치 할 일(To-do) 한 항목.
public struct TodoItem: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public var title: String
    public var isDone: Bool
    public let created: Date
    /// 완료한 시각. 완료 항목은 이 순서로 목록 아래에 모인다.
    public var completed: Date?

    public init(
        id: UUID = UUID(), title: String, isDone: Bool = false, created: Date = Date(),
        completed: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.isDone = isDone
        self.created = created
        self.completed = completed
    }
}

/// 노치 To-do 칸 폭. 가장 긴 항목·제목 줄에 맞추되 140–240pt 안에 둔다. 넘는 문구는 말줄임한다.
/// 폭은 도커를 열 때 정하고 열려 있는 동안은 바꾸지 않는다(가운데 정렬 도커가 입력·삭제마다 흔들리지 않게).
public enum TodoColumnPolicy {
    public static let minWidth: Double = 140
    public static let maxWidth: Double = 240

    /// 내용 폭(가장 넓은 줄)을 칸 폭으로 바꾼다.
    public static func columnWidth(contentWidth: Double) -> Double {
        min(max(contentWidth.rounded(.up), minWidth), maxWidth)
    }
}

/// 노치 할 일 목록의 규칙과 저장소. 최대 4개. Chap 안에만 저장하고(권한 없음, 동기화 없음) 설정 Export/Import에
/// 섞이지 않는다. 위치: `~/Library/Application Support/Chap/Todos.json`.
public struct TodoStore: Sendable {
    /// 담을 수 있는 최대 항목 수. 다른 목록 칸과 같은 4줄이라 스크롤 없이 한눈에 보인다.
    /// 꽉 차면 추가 줄이 사라지고, 완료 항목을 지우면 다시 생긴다.
    public static let maxItems = 4
    /// 한 항목 문구의 최대 길이(문자).
    public static let maxTitleLength = 200
    /// 스크롤 없이 보이는 줄 수. 다른 목록 칸과 같은 4줄.
    public static let visibleRows = 4

    public let fileURL: URL

    public init(fileURL: URL = TodoStore.defaultFileURL) {
        self.fileURL = fileURL
    }

    public static var defaultFileURL: URL {
        let base =
            FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support", isDirectory: true)
        return base.appendingPathComponent("Chap", isDirectory: true)
            .appendingPathComponent("Todos.json")
    }

    // MARK: - 파일

    /// 파일이 없거나 읽을 수 없으면 빈 목록이다. 상한을 넘는 뒤쪽 항목은 버리지 않고 그대로 읽는다.
    /// 해석하지 못한 파일은 `Todos.unreadable-<시각>.json`으로 옮겨 둔다. 그대로 두면 다음 저장이
    /// 빈 목록 기준으로 원본을 덮어쓴다.
    public func load(now: Date = Date()) -> [TodoItem] {
        guard let data = try? Data(contentsOf: fileURL) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let items = try? decoder.decode([TodoItem].self, from: data) { return items }
        preserveUnreadableFile(now: now)
        return []
    }

    private func preserveUnreadableFile(now: Date) {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let name =
            fileURL.deletingPathExtension().lastPathComponent + ".unreadable-"
            + formatter.string(from: now) + ".json"
        let destination = fileURL.deletingLastPathComponent().appendingPathComponent(name)
        guard !FileManager.default.fileExists(atPath: destination.path) else { return }
        try? FileManager.default.moveItem(at: fileURL, to: destination)
    }

    public func save(_ items: [TodoItem]) throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(items).write(to: fileURL, options: .atomic)
    }

    // MARK: - 규칙 (순수 함수)

    /// 저장할 문구: 앞뒤 공백·줄바꿈을 지우고 한 줄로, 상한 길이로 자른다. 비면 nil.
    public static func cleanedTitle(_ raw: String) -> String? {
        let oneLine = raw.components(separatedBy: .newlines).joined(separator: " ")
        let trimmed = oneLine.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }
        return trimmed.count > maxTitleLength ? String(trimmed.prefix(maxTitleLength)) : trimmed
    }

    /// 더 넣을 수 있는지.
    public static func canAdd(_ items: [TodoItem]) -> Bool { items.count < maxItems }

    /// 새 항목을 맨 뒤(할 일 중 마지막)에 더한다. 빈 문구거나 꽉 찼으면 그대로 돌려준다.
    public static func adding(_ raw: String, to items: [TodoItem], now: Date = Date())
        -> [TodoItem]
    {
        guard canAdd(items), let title = cleanedTitle(raw) else { return items }
        return items + [TodoItem(title: title, created: now)]
    }

    /// 완료를 켜고 끈다.
    public static func toggling(_ id: UUID, in items: [TodoItem], now: Date = Date()) -> [TodoItem]
    {
        items.map { item in
            guard item.id == id else { return item }
            var item = item
            item.isDone.toggle()
            item.completed = item.isDone ? now : nil
            return item
        }
    }

    /// 문구를 고친다. 비우면 항목을 지운다.
    public static func renaming(_ id: UUID, to raw: String, in items: [TodoItem]) -> [TodoItem] {
        guard let title = cleanedTitle(raw) else { return removing(id, from: items) }
        return items.map { item in
            guard item.id == id else { return item }
            var item = item
            item.title = title
            return item
        }
    }

    public static func removing(_ id: UUID, from items: [TodoItem]) -> [TodoItem] {
        items.filter { $0.id != id }
    }

    public static func clearingCompleted(_ items: [TodoItem]) -> [TodoItem] {
        items.filter { !$0.isDone }
    }

    /// 비운 항목을 되돌린다. 그사이 새로 넣은 항목은 지키고, 넣은 순서대로 다시 놓는다.
    /// 한도(4개)를 넘으면 되돌린 항목 중 앞쪽부터 채운다.
    public static func restoring(_ cleared: [TodoItem], into items: [TodoItem]) -> [TodoItem] {
        let existing = Set(items.map(\.id))
        let back = cleared.filter { !existing.contains($0.id) }
        let room = max(maxItems - items.count, 0)
        return ordered(items + back.prefix(room))
    }

    /// 보여 줄 순서: 넣은 순 그대로다. 완료해도 자리를 옮기지 않는다(체크·취소선만 바뀐다).
    public static func ordered(_ items: [TodoItem]) -> [TodoItem] {
        items.enumerated()
            .sorted { lhs, rhs in
                lhs.element.created == rhs.element.created
                    ? lhs.offset < rhs.offset : lhs.element.created < rhs.element.created
            }
            .map(\.element)
    }

    /// 완료 비율(0…1). 항목이 없으면 nil이라 진행 표시를 그리지 않는다.
    public static func progress(_ items: [TodoItem]) -> Double? {
        guard !items.isEmpty else { return nil }
        return Double(items.filter(\.isDone).count) / Double(items.count)
    }

    /// 모든 항목을 끝냈는지(항목이 하나 이상일 때만).
    public static func isAllDone(_ items: [TodoItem]) -> Bool {
        !items.isEmpty && items.allSatisfy(\.isDone)
    }

    /// 칸 제목 옆 짧은 개수: 남은 할 일 수. 없으면 nil.
    public static func remainingLabel(_ items: [TodoItem]) -> String? {
        let open = items.filter { !$0.isDone }.count
        return open > 0 ? "\(open)" : nil
    }
}

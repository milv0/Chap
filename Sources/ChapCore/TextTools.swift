import Foundation

// MARK: - Text Inspector

/// 노치 Text Tools 칸에 붙여 넣은 글자가 시각인지 JSON인지 규칙으로 알아내고, 바꾼 결과를 늘어놓는다(순수 로직).
/// AI·인터넷을 쓰지 않고, 아무것도 저장하지 않는다. 형식이 분명한 둘만 알아봐 판별이 틀리지 않게 한다.
public enum TextInspector {
    /// 결과 한 줄: 이름(`KST`, `Pretty`)과 값. 값은 누르면 복사된다.
    public struct Conversion: Equatable, Sendable {
        public let label: String
        public let value: String

        public init(_ label: String, _ value: String) {
            self.label = label
            self.value = value
        }
    }

    /// 판별한 유형 하나와 그 결과들.
    public struct Inspection: Equatable, Sendable {
        public let kind: Kind
        public let conversions: [Conversion]
    }

    public enum Kind: String, Sendable {
        case json, time, unixTime

        /// 칸에 보이는 유형 이름.
        public var title: String {
            switch self {
            case .json: return "JSON"
            case .time: return "Time"
            case .unixTime: return "Unix Time"
            }
        }
    }

    /// 판별한다. 비어 있으면 빈 배열.
    /// - Parameter timeZones: 시간을 보여 줄 시간대(Settings → Tools → Text Tools). 비어 있으면 UTC.
    public static func inspect(_ input: String, timeZones: [TimeZone]) -> [Inspection] {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return [] }
        let zones = timeZones.isEmpty ? [TimeZone(identifier: "UTC")!] : timeZones
        // 시각(정해진 형식·숫자 묶음)과 유닉스 시간, JSON만 알아본다. 둘 다 아니면 빈 배열.
        return [json(text), time(text, zones), unixTime(text, zones)].compactMap { $0 }
    }

    // MARK: Detectors

    private static func json(_ text: String) -> Inspection? {
        // 숫자·문자열 한 개는 JSON이어도 다른 유형이 더 맞다. 객체·배열만 JSON으로 본다.
        guard text.hasPrefix("{") || text.hasPrefix("["), let compact = minified(text),
            let pretty = serialized(text, options: [.prettyPrinted, .sortedKeys])
        else { return nil }
        return Inspection(
            kind: .json,
            conversions: [Conversion("Pretty", pretty), Conversion("Compact", compact)])
    }

    /// 날짜·시각 글자. 시간대 표시(`Z`, `+09:00`, `UTC`, `GMT`)가 없으면 UTC로 읽는다.
    private static func time(_ text: String, _ zones: [TimeZone]) -> Inspection? {
        guard let parsed = parseDate(text) else { return nil }
        var conversions = zones.map {
            Conversion(zoneLabel($0), format(parsed.date, in: $0))
        }
        conversions.append(
            Conversion("Unix", String(Int(parsed.date.timeIntervalSince1970.rounded(.down)))))
        if !parsed.hadZone {
            conversions.insert(Conversion("Zone", "UTC (none given)"), at: 0)
        }
        return Inspection(kind: .time, conversions: conversions)
    }

    /// 10자리(초) 또는 13자리(밀리초) 숫자 중 2000~2100년인 것.
    private static func unixTime(_ text: String, _ zones: [TimeZone]) -> Inspection? {
        guard [10, 13].contains(text.count), text.allSatisfy(\.isASCIIDigit),
            let number = Double(text)
        else { return nil }
        let seconds = text.count == 13 ? number / 1000 : number
        guard (946_684_800...4_102_444_800).contains(seconds) else { return nil }
        let date = Date(timeIntervalSince1970: seconds)
        var conversions = zones.map { Conversion(zoneLabel($0), format(date, in: $0)) }
        conversions.append(Conversion("ISO", iso8601(date)))
        if text.count == 13 { conversions.append(Conversion("Sec", String(Int(seconds)))) }
        return Inspection(kind: .unixTime, conversions: conversions)
    }

    // MARK: Helpers

    private static let posix = Locale(identifier: "en_US_POSIX")

    /// 시간대 이름: 흔한 약어(`KST`), 없으면 `GMT+9`. UTC는 `UTC`.
    /// `includesCity`면 도시를 붙인다(`KST (Seoul)`): 같은 약어를 쓰는 시간대가 많아 설정창에서 구분한다.
    public static func zoneLabel(_ zone: TimeZone, includesCity: Bool = false) -> String {
        if zone.identifier == "UTC" || zone.identifier == "GMT" { return "UTC" }
        let abbreviation = shortName(zone) ?? zone.abbreviation() ?? zone.identifier
        guard includesCity,
            let city = zone.identifier.split(separator: "/").last.map({
                $0.replacingOccurrences(of: "_", with: " ")
            })
        else { return abbreviation }
        return "\(abbreviation) (\(city))"
    }

    /// 흔히 쓰는 약어(KST·PST·CET 등). macOS 약어표(`abbreviationDictionary`)에서 찾고, 서머타임이면 DT 쪽을 고른다.
    /// 표에 없으면 nil(그때는 `GMT+9` 같은 시스템 약어를 쓴다).
    private static func shortName(_ zone: TimeZone, at date: Date = Date()) -> String? {
        let names = TimeZone.abbreviationDictionary
            .filter { $0.value == zone.identifier && !$0.key.hasPrefix("GMT") }
            .map(\.key).sorted()
        guard !names.isEmpty else { return nil }
        let daylight = zone.isDaylightSavingTime(for: date)
        return names.first { $0.hasSuffix(daylight ? "DT" : "ST") } ?? names.first
    }

    static func format(_ date: Date, in zone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = posix
        formatter.timeZone = zone
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.string(from: date)
    }

    private static func iso8601(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter.string(from: date)
    }

    /// 흔한 날짜 형식을 읽는다: ISO 8601(소수 초 포함), `yyyy-MM-dd HH:mm[:ss]`(+ 시간대),
    /// HTTP 날짜(`Fri, 26 Dec 2026 05:00:00 GMT`). 끝의 ` UTC`·` GMT`도 받는다.
    static func parseDate(_ text: String) -> (date: Date, hadZone: Bool)? {
        let iso = ISO8601DateFormatter()
        for options: ISO8601DateFormatter.Options in [
            [.withInternetDateTime], [.withInternetDateTime, .withFractionalSeconds],
        ] {
            iso.formatOptions = options
            if let date = iso.date(from: text) { return (date, true) }
        }
        let formatter = DateFormatter()
        formatter.locale = posix
        formatter.timeZone = TimeZone(identifier: "UTC")
        let zoned = [
            "yyyy-MM-dd HH:mm:ss ZZZZZ", "yyyy-MM-dd HH:mm:ss Z", "yyyy-MM-dd HH:mm:ss zzz",
            "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ", "EEE, dd MMM yyyy HH:mm:ss zzz",
        ]
        for format in zoned {
            formatter.dateFormat = format
            if let date = formatter.date(from: text) { return (date, true) }
        }
        let plain = [
            "yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd HH:mm",
            "yyyy-MM-dd'T'HH:mm:ss.SSS", "yyyy/MM/dd HH:mm:ss",
        ]
        for format in plain {
            formatter.dateFormat = format
            if let date = formatter.date(from: text) { return (date, false) }
        }
        return looseDate(text)
    }

    /// 형식이 정해지지 않은 날짜를 숫자 묶음으로 읽는다: `2026 1226 05:00`, `20261226 0500`,
    /// `2026.12.26 5:00`, `202612260500`, `2026/12/26 5pm KST`. 첫 숫자는 2000~2100년이어야 한다
    /// (유닉스 시간 `1798261200`처럼 18·17로 시작하는 숫자가 날짜로 잡히지 않는다).
    static func looseDate(_ text: String) -> (date: Date, hadZone: Bool)? {
        var body = text.trimmingCharacters(in: .whitespaces)
        let zone = trailingZone(&body)
        let lowered = body.lowercased()
        let isPM = lowered.hasSuffix("pm") || lowered.contains(" pm")
        let isAM = lowered.hasSuffix("am") || lowered.contains(" am")
        // 숫자 묶음만 남긴다. 구분자(공백·-·/·.·:·T·년월일시분)는 무엇이든 된다.
        var runs = body.split(whereSeparator: { !$0.isASCII || !$0.isNumber }).map(String.init)
        guard let first = runs.first, first.count >= 4 else { return nil }

        // 날짜: 첫 묶음에서 연·월·일을 꺼낸다(붙어 있어도, 떨어져 있어도).
        var digits = first
        runs.removeFirst()
        let year = Int(digits.prefix(4))
        digits = String(digits.dropFirst(4))
        func take(_ count: Int) -> Int? {
            if digits.isEmpty {
                guard !runs.isEmpty else { return nil }
                digits = runs.removeFirst()
                // 떨어져 쓴 월·일(`12 26`)은 한 묶음이 1~2자리다. 붙여 쓴 `1226`은 앞에서부터 나눈다.
                if digits.count <= 2 {
                    defer { digits = "" }
                    return Int(digits)
                }
            }
            let part = digits.prefix(count)
            digits = String(digits.dropFirst(count))
            return Int(part)
        }
        guard let year, (2000...2100).contains(year), let month = take(2), let day = take(2),
            (1...12).contains(month), (1...31).contains(day)
        else { return nil }

        // 시각: 남은 숫자에서 시·분·초(없으면 0시).
        var hour = 0
        var minute = 0
        var second = 0
        if let value = take(2) {
            hour = value
            minute = take(2) ?? 0
            second = take(2) ?? 0
        }
        if isPM, hour < 12 { hour += 12 }
        if isAM, hour == 12 { hour = 0 }
        guard (0...23).contains(hour), (0...59).contains(minute), (0...59).contains(second),
            digits.isEmpty, runs.isEmpty
        else { return nil }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone ?? TimeZone(identifier: "UTC")!
        let components = DateComponents(
            year: year, month: month, day: day, hour: hour, minute: minute, second: second)
        guard let date = calendar.date(from: components),
            calendar.component(.day, from: date) == day
        else { return nil }
        return (date, zone != nil)
    }

    /// 끝의 시간대 표시를 떼어 낸다: `Z`, `UTC`, `GMT`, `KST` 같은 약어, `+09:00`·`+0900`.
    private static func trailingZone(_ text: inout String) -> TimeZone? {
        guard
            let range = text.range(
                of: #"\s*(Z|[A-Za-z]{3,4}|[+-]\d{2}:?\d{2})$"#, options: .regularExpression)
        else { return nil }
        let token = text[range].trimmingCharacters(in: .whitespaces)
        let zone: TimeZone?
        if token == "Z" {
            zone = TimeZone(identifier: "UTC")
        } else if token.first == "+" || token.first == "-" {
            let digits = token.dropFirst().filter(\.isNumber)
            let hours = Int(digits.prefix(2)) ?? 0
            let minutes = Int(digits.suffix(2)) ?? 0
            let sign = token.first == "-" ? -1 : 1
            zone = TimeZone(secondsFromGMT: sign * (hours * 3600 + minutes * 60))
        } else {
            // am·pm은 시간대가 아니다.
            zone =
                ["am", "pm"].contains(token.lowercased())
                ? nil : TimeZone(abbreviation: token.uppercased())
        }
        if zone != nil { text.removeSubrange(range) }
        return zone
    }

    private static func serialized(_ text: String, options: JSONSerialization.WritingOptions)
        -> String?
    {
        guard let object = try? JSONSerialization.jsonObject(with: Data(text.utf8)),
            let data = try? JSONSerialization.data(
                withJSONObject: object, options: options.union([.withoutEscapingSlashes]))
        else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func minified(_ text: String) -> String? {
        serialized(text, options: [.sortedKeys])
    }

}

// MARK: - Time Zone Choices

/// Settings → Tools → Text Tools의 시간대. 시간대 ID(`Asia/Seoul`)로 저장한다.
public enum TextToolsTimeZones {
    public static let maximumCount = 4
    /// 처음: 이 Mac의 시간대와 UTC.
    public static var defaultIdentifiers: [String] {
        normalized([TimeZone.current.identifier, "UTC"])
    }

    /// 알 수 없는 ID·중복을 빼고 최대 4개로.
    public static func normalized(_ identifiers: [String]) -> [String] {
        var seen = Set<String>()
        return identifiers.filter { id in
            guard TimeZone(identifier: id) != nil, !seen.contains(id) else { return false }
            seen.insert(id)
            return true
        }.prefix(maximumCount).map { $0 }
    }

    /// Add 메뉴에 지역별로 묶어 보여 줄 ID들. `Etc/`·옛 이름은 뺀다.
    public static func groupedChoices() -> [(region: String, identifiers: [String])] {
        let regions = [
            "Asia", "Europe", "America", "Australia", "Pacific", "Africa", "Atlantic", "Indian",
        ]
        let all = TimeZone.knownTimeZoneIdentifiers
        return regions.compactMap { region in
            let ids = all.filter { $0.hasPrefix(region + "/") }.sorted()
            return ids.isEmpty ? nil : (region, ids)
        }
    }
}

extension Character {
    fileprivate var isASCIIDigit: Bool { isASCII && isNumber }
}

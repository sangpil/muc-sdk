/// 언어 하나 — 언어 표지 글자 그대로(`ko` · `en` · `zh-Hant`). 글 표의 언어 폴더(`<표지>.lproj`)와 같은 글자다.
///
/// **열린 꼴**이다 — 아는 언어는 상수이고, 모르는 언어도 글자 그대로 든다. `known` 은 이 SDK 가 이름을 아는 언어이지 프로젝트가 싣는 언어가 아니다(그것은 `ProjectLanguages`).
/// 언어를 글자로 받는 손(`ModelWords` · 말 읽기)에는 `rawValue` 를 그대로 건넨다.
public struct LanguageCode: RawRepresentable, Codable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    public static let korean = LanguageCode(rawValue: "ko")
    public static let english = LanguageCode(rawValue: "en")
    /// 이 SDK 가 이름을 아는 언어 — 차례 그대로.
    public static let known: [LanguageCode] = [.korean, .english]

    /// 그 언어인가 — 지역 · 글자 갈래가 붙은 표지(`ko-KR`)도 그 언어이고, 대소문자는 가리지 않는다.
    func speaks(_ language: LanguageCode) -> Bool {
        self == language || rawValue.prefix { $0 != "-" && $0 != "_" }.lowercased() == language.rawValue
    }

    public init(from decoder: Decoder) throws { rawValue = try decoder.singleValueContainer().decode(String.self) }
    public func encode(to encoder: Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) }
}

/// 프로젝트가 다루는 언어 — 글이 처음 적히는 바탕 언어 · 사람이 고를 수 있는 언어 · 글을 옮기는 중인 언어.
public struct ProjectLanguages: Hashable, Sendable {
    /// 바탕 언어 — 다른 언어에 글이 빠지면 이 언어의 글로 떨어진다. 늘 `shipping` 에 든다.
    public let base: LanguageCode
    /// 싣는 언어 — 사람이 고르는 목록의 차례 그대로.
    public let shipping: [LanguageCode]
    /// 준비 중인 언어 — 고르는 목록에 없고 `CurrentLanguage` 도 열지 않는다. 여는 손은 `opening(_:)` 하나다.
    public let preparing: [LanguageCode]

    /// 겹친 언어는 하나로 접는다 — 바탕 언어가 `shipping` 에 없으면 맨 앞에 넣고, 이미 싣는 언어는 `preparing` 에서 뺀다.
    public init(base: LanguageCode, shipping: [LanguageCode], preparing: [LanguageCode] = []) {
        let shipped = Self.once(shipping.contains(base) ? shipping : [base] + shipping)
        self.base = base
        self.shipping = shipped
        self.preparing = Self.once(preparing).filter { !shipped.contains($0) }
    }

    /// 준비 중인 언어 하나를 연 사본 — 그 언어의 화면을 켜기 앞에 보는 자리(실행 인자 · 화면 찍기)만 부른다. `preparing` 에 없는 언어면 그대로다.
    public func opening(_ code: LanguageCode) -> ProjectLanguages {
        guard preparing.contains(code) else { return self }
        return ProjectLanguages(base: base, shipping: shipping + [code], preparing: preparing)
    }

    private static func once(_ codes: [LanguageCode]) -> [LanguageCode] {
        var seen: Set<LanguageCode> = []
        return codes.filter { seen.insert($0).inserted }
    }
}

/// 사람이 고른 것 — 기기의 언어를 따르거나, 언어 하나를 못 박거나.
public enum LanguageChoice: Hashable, Sendable {
    /// 기기의 언어 차례를 따른다.
    case system
    /// 이 언어로.
    case fixed(LanguageCode)

    /// 저장 글에서 — 없거나 비었거나 `system` 이면 `.system`, 그 밖은 그 언어 표지다.
    public init(stored: String?) {
        switch stored {
        case nil, "", Self.systemWord: self = .system
        case let code?: self = .fixed(LanguageCode(rawValue: code))
        }
    }

    /// 저장 글 — `system` 이나 언어 표지. `init(stored:)` 로 되읽으면 같은 값이다.
    public var stored: String {
        switch self {
        case .system: Self.systemWord
        case .fixed(let code): code.rawValue
        }
    }

    private static let systemWord = "system"
}

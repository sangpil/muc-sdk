import ProjectFormat

// MARK: layers[].composition

/// 층의 구성 서술 — 층이 IA 문서에서 읽는 칸(마디의 구성 칸 · 허브 슬롯의 항목 칸)이 무엇이고 어떤 꼴인가. 프로젝트의 낱말(구성 칸 이름 · 기호 · 이름)은
/// 프로젝트가 정하고, 엔진은 이 서술로 일반 편집기의 칸을 세우고 IA 문서의 그 칸을 읽기에서 잰다(`CompositionField.Kind.accepts`). 저장은 IA 문서(엔진).
public struct LayerComposition: Codable, Equatable, Sendable {
    /// 마디에서 이 층의 구성이 사는 칸 하나 — 칸 이름(마디 JSON 의 키) · 사람이 읽는 이름.
    public struct NodeKey: Codable, Hashable, Sendable {
        public var key: String
        public var label: String
        public init(key: String, label: String) { self.key = key; self.label = label }
    }
    /// 구성 칸이 사는 마디 칸들(첫 칸이 기본).
    public var nodeKeys: [NodeKey]
    /// 구성 객체의 칸들(차례 = 편집기의 차례).
    public var fields: [CompositionField]
    /// 허브 슬롯 하나의 항목(`Hub.items[슬롯]`) 칸들 — nil 이면 이 층은 허브 항목을 읽지 않는다.
    public var hubItem: [CompositionField]?

    public init(nodeKeys: [NodeKey], fields: [CompositionField], hubItem: [CompositionField]? = nil) {
        self.nodeKeys = nodeKeys; self.fields = fields; self.hubItem = hubItem
    }

    /// 구성 객체 하나를 잰다 — 객체가 아니거나 서술의 칸이 꼴에 맞지 않으면 그 칸 이름 · 까닭(서술 밖 칸은 읽기가 무시하므로 재지 않는다 · 널은 비운 칸).
    public static func problems(_ value: JSONValue, fields: [CompositionField]) -> [String] {
        guard case .object(let o) = value else { return ["구성이 객체가 아니다"] }
        return fields.compactMap { f in
            guard let v = o[f.key], v != .null else { return nil }
            return f.kind.accepts(v) ? nil : "\(f.key) — \(f.kind.rawValue) 꼴이 아니다"
        }
    }
}

/// 구성 칸 하나 — 키 · 종류 · 사람이 읽는 이름 · 고를 값(`choice`) · 기본값 · 도움말 · 보이는 조건 · 기준 칸 · 앱이 읽나 · 그 칸이 정하는 조각의 표식.
public struct CompositionField: Codable, Equatable, Sendable {
    /// 칸 종류 — JSON 꼴과 편집기의 컨트롤을 함께 정한다. 열린 꼴: 아는 종류 여덟(`known`) · 프로젝트가 서술로 더한 종류도 글자 그대로 든다
    /// (엔진의 일반 편집기는 모르는 종류를 글 칸으로 세운다 · 꼴은 재지 않는다).
    public struct Kind: RawRepresentable, Codable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        /// 참거짓 — 토글
        public static let bool = Kind(rawValue: "bool")
        /// 글 한 줄 — 글 칸
        public static let text = Kind(rawValue: "text")
        /// 기호 이름(SF Symbol) 하나 — 기호 칸
        public static let symbol = Kind(rawValue: "symbol")
        /// 고르는 낱말 하나(`choices`) — 고르기
        public static let choice = Kind(rawValue: "choice")
        /// 기호 이름 목록(차례 있음) — 기호 칩 목록
        public static let symbols = Kind(rawValue: "symbols")
        /// 기준 칸(`of`)의 값 → 이름 — 이름 표
        public static let labels = Kind(rawValue: "labels")
        /// 기준 칸(`of`) 목록의 부분 집합 — 켜고 끄기 목록
        public static let subset = Kind(rawValue: "subset")
        /// 허브 슬롯 화면(IA id) 하나 — 슬롯 고르기
        public static let slot = Kind(rawValue: "slot")
        /// 이 SDK 가 아는 종류 — 차례 그대로.
        public static let known: [Kind] = [.bool, .text, .symbol, .choice, .symbols, .labels, .subset, .slot]
        public init(from decoder: Decoder) throws { rawValue = try decoder.singleValueContainer().decode(String.self) }
        public func encode(to encoder: Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) }

        /// 이 종류의 JSON 꼴인가 — 모르는 종류는 참(재지 않는다).
        public func accepts(_ v: JSONValue) -> Bool {
            func strings(_ a: [JSONValue]) -> Bool { a.allSatisfy { if case .string = $0 { true } else { false } } }
            switch self {
            case .bool: if case .bool = v { return true } else { return false }
            case .text, .symbol, .choice, .slot: if case .string = v { return true } else { return false }
            case .symbols, .subset: if case .array(let a) = v { return strings(a) } else { return false }
            case .labels: if case .object(let o) = v { return strings(Array(o.values)) } else { return false }
            default: return true
            }
        }
    }
    /// 고를 값 하나 — 낱말 · 이름 · 기호(nil = 기호 없음).
    public struct Choice: Codable, Hashable, Sendable {
        public var value: String
        public var label: String
        public var symbol: String?
        public init(value: String, label: String, symbol: String? = nil) { self.value = value; self.label = label; self.symbol = symbol }
    }
    public var key: String
    public var kind: Kind
    public var label: String
    /// `choice` 의 값들(차례 그대로).
    public var choices: [Choice]?
    /// 칸을 적지 않았을 때의 뜻(읽기의 기본값) — nil 이면 비운 칸(없음).
    public var defaultValue: JSONValue?
    /// 마우스를 올리면 뜨는 한 줄.
    public var help: String?
    /// 이 칸이 서는 조건 — 같은 객체의 `bool` 칸 이름(그 칸이 참일 때만 선다 · nil = 늘).
    public var when: String?
    /// `labels` · `subset` 의 기준 칸(같은 객체의 `symbols` 칸 이름).
    public var of: String?
    /// 앱이 이 칸을 읽나 — 참 = 앱이 이 칸의 값으로 그린다 · 거짓 = 앱은 제 코드로 정한다(이 칸은 미리보기에만 선다) · nil = 밝히지 않음(모름).
    /// 엔진은 거짓인 칸에 「미리보기만」 표지를 단다 — 값의 꼴 · 저장은 그대로다.
    public var appReads: Bool?
    /// 이 칸이 정하는 크롬 조각의 표식 앞머리(층이 낸 요소 id 가 이 글자로 시작하면 그 칸의 조각) — 미리보기에서 그 조각을 누르면 엔진이 이 칸을 고른다.
    /// nil = 짝 없음.
    public var snap: String?

    public init(key: String, kind: Kind, label: String, choices: [Choice]? = nil, defaultValue: JSONValue? = nil, help: String? = nil,
                when: String? = nil, of: String? = nil) {
        self.key = key; self.kind = kind; self.label = label; self.choices = choices; self.defaultValue = defaultValue
        self.help = help; self.when = when; self.of = of
    }
    /// 앱이 읽나 · 조각의 표식까지 — `appReads` 는 기본값 없이 받는다(위의 손과 겹치지 않게 · 6.x 의 공개 손은 그대로 둔다).
    public init(key: String, kind: Kind, label: String, choices: [Choice]? = nil, defaultValue: JSONValue? = nil, help: String? = nil,
                when: String? = nil, of: String? = nil, appReads: Bool?, snap: String? = nil) {
        self.init(key: key, kind: kind, label: label, choices: choices, defaultValue: defaultValue, help: help, when: when, of: of)
        self.appReads = appReads; self.snap = snap
    }

    /// 층이 낸 요소 id 하나가 이 칸의 조각인가 — 표식 앞머리와 같거나 그 뒤가 `.` 로 이어진다(`bar.top` 은 `bar.top` · `bar.top.title` 이지 `bar.topline` 이 아니다).
    /// 글자로 잰다 — 칸의 같음(`==` — 정준 동치)과 같은 셈이라 정규화 꼴만 다른 표식(`é` ⟂ `e` + 결합 부호)은 같은 조각을 갖는다 · 결합 부호가 붙은 글자는 경계가 아니다.
    /// 표식이 없거나 빈 칸은 아무 조각도 갖지 않는다.
    public func owns(element id: String) -> Bool {
        guard let snap, !snap.isEmpty, id.hasPrefix(snap) else { return false }
        let rest = id.dropFirst(snap.count)
        return rest.isEmpty || rest.first == "."
    }
}

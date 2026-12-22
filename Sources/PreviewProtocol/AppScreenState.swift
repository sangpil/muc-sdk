import ProjectFormat

// MARK: hello.ia.states

/// 앱 화면의 상태 하나 — 앱이 그 화면을 그 꼴로 여는 손이 있는 것. 정본은 앱 코드다(여는 손과 목록이 한 자리 — 적힌 것과 열리는 것이 갈리지 않게).
/// 엔진은 이 값으로 상태를 청하고(앱의 실행 인자 · 링크) 그 상태의 그림을 찍어 보인다 · 뜻(데이터 벌 · 띄우는 꼴 · 소스 자리)은 프로젝트가 정한다.
/// 칸은 모두 선택(빠지면 빈 글 · 기본 · nil — 모르는 칸은 `extra` 로 보존).
public struct AppScreenState: Codable, Equatable, Sendable {
    /// 상태의 종류 — 열린 꼴: 아는 낱말 다섯(`known`) · 프로젝트가 더한 낱말도 글자 그대로 든다(엔진은 모르는 낱말을 글자 그대로 보인다).
    public struct Kind: RawRepresentable, Codable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        /// 대표 — 그 화면을 보통 꼴로 연 것
        public static let main = Kind(rawValue: "main")
        /// 빈 — 보일 것이 없을 때
        public static let empty = Kind(rawValue: "empty")
        /// 많음 — 보일 것이 넘칠 때
        public static let many = Kind(rawValue: "many")
        /// 오류 — 실패를 알릴 때
        public static let error = Kind(rawValue: "error")
        /// 모드 — 부모 화면이 다른 꼴로 바뀐 것
        public static let mode = Kind(rawValue: "mode")
        /// 이 SDK 가 아는 낱말 — 차례 그대로.
        public static let known: [Kind] = [.main, .empty, .many, .error, .mode]
        public init(from decoder: Decoder) throws { rawValue = try decoder.singleValueContainer().decode(String.self) }
        public func encode(to encoder: Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) }
    }
    /// 띄우는 꼴 — 열린 꼴: 아는 낱말 넷(`known`). 앱이 적는다(모드 · 얹힘은 앱만 안다).
    public struct Present: RawRepresentable, Codable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        /// 화면 전체(기본)
        public static let screen = Present(rawValue: "screen")
        /// 시트 — 부모 화면 위에 뜬 그대로
        public static let sheet = Present(rawValue: "sheet")
        /// 부모 화면의 모드
        public static let mode = Present(rawValue: "mode")
        /// 얹힘 — 부모 화면 위의 띠 · 카드 · 막대
        public static let band = Present(rawValue: "band")
        /// 이 SDK 가 아는 낱말 — 차례 그대로.
        public static let known: [Present] = [.screen, .sheet, .mode, .band]
        public init(from decoder: Decoder) throws { rawValue = try decoder.singleValueContainer().decode(String.self) }
        public func encode(to encoder: Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) }
    }

    /// 화면 — IA 문서 마디 id.
    public var screen: String = ""
    /// 상태 id — 그 화면 안에서 하나뿐인 짧은 낱말.
    public var id: String = ""
    /// 사람이 읽는 이름.
    public var label: String = ""
    public var kind: Kind = .main
    /// 예시 데이터 벌의 이름 — nil = 프로젝트의 기본 예시.
    public var data: String?
    public var present: Present = .screen
    /// 그 화면 뷰가 사는 소스 파일(프로젝트 뿌리 기준 상대 경로) — nil = 적지 않음. 한 화면의 상태는 같은 파일을 적는다.
    public var source: String?
    /// 시안 — 이 상태의 다른 꼴들(차례 있는 목록 · 앱이 뷰로 나란히 둔다). nil = 시안 없음(지금 꼴 하나). 적으면 **모든 시안이 제 id 를 갖는다**
    /// (지금 코드의 꼴도 id 하나 — 차례를 바꾸거나 첫 시안을 지워도 남은 시안의 그림 · 의견의 이름이 바뀌지 않게). 상태를 여는 문은 `<상태>=<시안>` 을 받는다(`site`).
    public var variants: [AppScreenVariant]?
    /// 이 SDK 가 모르는 칸.
    public var extra: [String: JSONValue] = [:]

    /// 빈 값 — 칸은 하나씩 채운다.
    public init() {}
    public init(screen: String, id: String, label: String, kind: Kind = .main, data: String? = nil, present: Present = .screen, source: String? = nil,
                variants: [AppScreenVariant]? = nil) {
        self.screen = screen; self.id = id; self.label = label; self.kind = kind; self.data = data; self.present = present; self.source = source
        self.variants = variants
    }

    /// 상태를 부르는 한 낱말 — `<화면>#<상태 id>`(앱의 상태 여는 문이 받는 값과 같은 글자).
    public var key: String { screen + "#" + id }

    // MARK: 시안 자리 — `<상태>[=<시안>]`

    /// 상태와 시안을 가르는 글자 — 상태 · 시안 · 화면 id 에 쓰지 못한다.
    public static let variantSeparator: Character = "="

    /// 시안 자리의 글자 — 시안이 없으면 상태 id 그대로 · 있으면 `<상태>=<시안>`(앱의 상태 여는 문 · 의견 기록의 시안 자리 · 그림 이름이 같은 글자를 쓴다).
    public static func site(state: String, variant: String?) -> String {
        guard let variant, !variant.isEmpty else { return state }
        return state + String(variantSeparator) + variant
    }

    /// 시안 자리의 글자를 (상태 · 시안)으로 푼다 — 가르는 글자가 없으면 시안 nil · 처음 `=` 에서 가른다(상태 id 에는 `=` 이 들지 않는다).
    public static func split(site: String) -> (state: String, variant: String?) {
        guard let i = site.firstIndex(of: variantSeparator) else { return (site, nil) }
        let v = String(site[site.index(after: i)...])
        return (String(site[..<i]), v.isEmpty ? nil : v)
    }

    /// 그 시안(id) — 없으면 nil.
    public func variant(_ id: String) -> AppScreenVariant? { variants?.first { $0.id == id } }

    /// id 의 글자 규칙 — 영소문자 · 숫자 · `-` 만(비지 않음). 상태 · 시안 id 가 따른다(청 값의 `#` · `@`, 그림 이름의 `.`, 시안 자리의 `=` 와 겹치지 않게).
    public static func isValidID(_ id: String) -> Bool {
        !id.isEmpty && id.utf8.allSatisfy { ($0 >= UInt8(ascii: "a") && $0 <= UInt8(ascii: "z")) || ($0 >= UInt8(ascii: "0") && $0 <= UInt8(ascii: "9")) || $0 == UInt8(ascii: "-") }
    }

    /// 상태 id 의 예약어 — 그림 이름의 마디로 서는 낱말(테마 `light` · `dark` · 기기 종류 `iphone` · `ipad` · `mac`). 상태 id 로 쓰면 그림 이름이 겹친다.
    public static let reservedIDs: Set<String> = ["light", "dark", "iphone", "ipad", "mac"]

    /// 상태 목록 하나를 잰다 — 빈 화면 · 빈 id · 한 화면 안에서 겹친 id · `#` · `=` 이 든 화면 · id 글자 규칙 밖(영소문자 · 숫자 · `-` — `isValidID`) ·
    /// 예약어 id(`reservedIDs`) · 한 화면의 상태들이 다른 `source` · 소스가 프로젝트 뿌리 밖(절대 경로 · `~` · `..` 토막 · NUL — 파일 시스템이 보는 바이트로 잰다) ·
    /// 시안 — 빈 목록 · 규칙 밖 · 겹친 시안 id · 뿌리 밖 시안 소스면 까닭 한 줄씩(목록 차례). 빈 목록이면 문제 없음.
    public static func problems(_ states: [AppScreenState]) -> [String] {
        struct Pair: Hashable { let screen: String, id: String }
        var out: [String] = []
        var seen: Set<Pair> = []
        var sources: [String: String] = [:]
        for s in states {
            if s.screen.isEmpty { out.append("화면이 빈 상태 — id \(s.id)"); continue }
            if s.id.isEmpty { out.append("\(s.screen) — id 가 빈 상태") ; continue }
            // `#` 은 바이트로 잰다(결합 글자가 붙어 글자 군집 하나가 된 `#` 도 — 합친 열쇠를 가르는 것은 바이트다)
            if s.screen.utf8.contains(UInt8(ascii: "#")) || s.id.utf8.contains(UInt8(ascii: "#")) { out.append("\(s.key) — 화면 · id 에 # 을 쓰지 않는다") }
            if s.screen.utf8.contains(UInt8(ascii: "=")) { out.append("\(s.key) — 화면 id 에 = 을 쓰지 않는다(시안 자리의 가르는 글자)") }
            if !isValidID(s.id) { out.append("\(s.key) — 상태 id 는 영소문자 · 숫자 · - 만 쓴다") }
            if reservedIDs.contains(s.id) { out.append("\(s.key) — 상태 id 가 예약어다(\(reservedIDs.sorted().joined(separator: " · ")) — 그림 이름의 테마 · 기기 마디와 겹친다)") }
            if !seen.insert(Pair(screen: s.screen, id: s.id)).inserted { out.append("\(s.key) — 한 화면 안에서 겹친 id") }
            if let vs = s.variants {
                if vs.isEmpty { out.append("\(s.key) — 시안 목록이 비었다(시안이 없으면 칸을 적지 않는다)") }
                var ids: Set<String> = []
                for v in vs {
                    if !isValidID(v.id) { out.append("\(s.key)=\(v.id) — 시안 id 는 영소문자 · 숫자 · - 만 쓴다") }
                    if !ids.insert(v.id).inserted { out.append("\(s.key)=\(v.id) — 한 상태 안에서 겹친 시안 id") }
                    if let src = v.source, !isInside(src) { out.append("\(s.key)=\(v.id) — 시안 source 는 프로젝트 뿌리 기준 상대 경로다(\(src))") }
                }
            }
            if let src = s.source {
                if !isInside(src) { out.append("\(s.key) — source 는 프로젝트 뿌리 기준 상대 경로다(\(src))") }
                if let first = sources[s.screen], first != src { out.append("\(s.key) — 한 화면의 상태가 다른 source 를 적었다(\(first) ⟂ \(src))") }
                else { sources[s.screen] = src }
            }
        }
        return out
    }

    /// 프로젝트 뿌리 안의 상대 경로인가 — UTF-8 바이트로(글자 군집이 아니라 파일 시스템이 보는 꼴): 비지 않고 · `/` · `~` 로 시작하지 않고 ·
    /// NUL 이 없고 · `/` 로 가른 토막에 `..` 가 없다.
    static func isInside(_ path: String) -> Bool {
        let bytes = Array(path.utf8)
        guard let first = bytes.first, first != UInt8(ascii: "/"), first != UInt8(ascii: "~"), !bytes.contains(0) else { return false }
        return !bytes.split(separator: UInt8(ascii: "/"), omittingEmptySubsequences: false).contains { $0.elementsEqual("..".utf8) }
    }

    enum CodingKeys: String, CodingKey, CaseIterable { case screen, id, label, kind, data, present, source, variants }
    static let known = Set(CodingKeys.allCases.map(\.rawValue))
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        screen = try c.decodeIfPresent(String.self, forKey: .screen) ?? ""
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? ""
        label = try c.decodeIfPresent(String.self, forKey: .label) ?? ""
        kind = try c.decodeIfPresent(Kind.self, forKey: .kind) ?? .main
        data = try c.decodeIfPresent(String.self, forKey: .data)
        present = try c.decodeIfPresent(Present.self, forKey: .present) ?? .screen
        source = try c.decodeIfPresent(String.self, forKey: .source)
        variants = try c.decodeIfPresent([AppScreenVariant].self, forKey: .variants)
        extra = try ExtraKeys.decode(from: decoder, known: Self.known)
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(screen, forKey: .screen); try c.encode(id, forKey: .id); try c.encode(label, forKey: .label); try c.encode(kind, forKey: .kind)
        try c.encodeIfPresent(data, forKey: .data); try c.encode(present, forKey: .present); try c.encodeIfPresent(source, forKey: .source)
        try c.encodeIfPresent(variants, forKey: .variants)
        try ExtraKeys.encode(extra, to: encoder, known: Self.known)
    }
}

/// 상태의 시안 하나 — 앱이 그 상태의 다른 꼴로 둔 뷰. 엔진은 시안마다 찍힌 장을 보이고 어느 시안을 이을지만 적는다(그리지도 만들지도 않는다).
/// 칸은 모두 선택(빠지면 빈 글 · nil — 모르는 칸은 `extra` 로 보존).
public struct AppScreenVariant: Codable, Equatable, Sendable {
    /// 시안 id — 그 상태 안에서 하나뿐(영소문자 · 숫자 · `-` — `AppScreenState.isValidID`).
    public var id: String = ""
    /// 사람이 읽는 이름.
    public var label: String = ""
    /// 그 시안의 뷰가 사는 소스(프로젝트 뿌리 기준 상대 경로) — nil = 상태의 소스.
    public var source: String?
    /// 이 SDK 가 모르는 칸.
    public var extra: [String: JSONValue] = [:]

    public init() {}
    public init(id: String, label: String, source: String? = nil) { self.id = id; self.label = label; self.source = source }

    enum CodingKeys: String, CodingKey, CaseIterable { case id, label, source }
    static let known = Set(CodingKeys.allCases.map(\.rawValue))
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? ""
        label = try c.decodeIfPresent(String.self, forKey: .label) ?? ""
        source = try c.decodeIfPresent(String.self, forKey: .source)
        extra = try ExtraKeys.decode(from: decoder, known: Self.known)
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id); try c.encode(label, forKey: .label); try c.encodeIfPresent(source, forKey: .source)
        try ExtraKeys.encode(extra, to: encoder, known: Self.known)
    }
}

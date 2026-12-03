import DesignTokens
import Foundation
import ProjectFormat

// 호스트가 `hello` 에 싣는 **프로젝트의 데이터** — 엔진이 프로젝트의 코드를 링크하지 않고 그 값을 받는 자리(정본 `Docs/SDK.md` §2).
// 값은 전부 프로젝트가 정하고(낱말 · 크기 · 생성물) 엔진은 뜻을 모른 채 받아 쓴다. 칸은 모두 선택이다 — 싣지 않은 호스트(데이터가 없는 프로젝트)면
// 엔진은 그 칸이 없는 길로 선다. 프로젝트 데이터의 꼴(`IAInfo` · `DeviceFrameInfo` · `CalloutValues`) 안의 칸도 모두 선택이다(빠지면 기본값 · 모르는 칸은 `extra` 로
// 보존) — 프로젝트가 다듬을 때마다 바뀌는 칸을 필수 칸으로 얼리지 않는다. 자료 안의 꼴은 제 판을 싣는다(콜아웃 값의 칸 `v` — 판 칸만은 필수 ·
// IA 문서 `IADoc.version`).
//
//   hello.ia            IA 낱말 — 앱이 실제로 여는 화면 · 진입 손의 낱말과 이름 · 탭마다 손 · 앱에 뷰가 아직 없는 화면 · 화면마다 상태 목록
//   hello.frames        기기 틀 — 틀의 낱말 · 폼팩터 · 크기 · 코너 · 안전영역 · 편집기 기기 틀의 씬 띠
//   hello.tokensBuilt   빌드된 표 요약 — 호스트(와 같은 소스로 빌드되는 앱)가 굳혀 든 토큰 값. 엔진이 읽은 정본과 다르면 「재빌드 필요」(`BuiltTokens.differs`)
//   screens[].fixtureColorUsage   픽스처가 데이터로 고른 색 역할의 수(`ScreenInfo`)
//   layers[].composition          층의 구성 서술 — 층이 IA 문서에서 읽는 칸의 꼴(`LayerInfo` · `LayerComposition`) · 일반 편집기가 이것으로 칸을 그린다
//   frame.layers[].data           콜아웃 층의 푼 값(`CalloutValues` — 태그 꼴 · pt · hex)

// MARK: hello.ia

/// IA 낱말 — 프로젝트의 IA 상수(앱 코드)가 정본인 값. 엔진의 화면 지도 · 흐름 · 읽기 검사가 이 값으로 선다. 칸은 모두 선택(빠지면 빈 값).
public struct IAInfo: Codable, Equatable, Sendable {
    /// 진입 손 하나 — IA 문서 `JumpEntry.control` 의 낱말 · 사람이 읽는 이름.
    public struct EntryWord: Codable, Hashable, Sendable {
        public var control: String
        public var label: String
        public init(control: String, label: String) { self.control = control; self.label = label }
    }
    /// 앱이 실제로 여는 화면(IA id · 이름 차례).
    public var appScreens: [String] = []
    /// 진입 손의 낱말 전부 — 차례 그대로(읽기 검사는 이 목록 밖의 손을 거부한다).
    public var entryWords: [EntryWord] = []
    /// 탭(IA id) → 그 탭에서 앱이 실제로 세우는 손의 낱말.
    public var entryHands: [String: [String]] = [:]
    /// 앱에 뷰가 아직 없는 화면(IA id · 이름 차례).
    public var planned: [String] = []
    /// 앱이 여는 화면의 상태 목록(`AppScreenState` — 화면마다 앱이 적은 차례 · 화면의 첫 상태가 그 화면의 대표). 정본은 앱 코드(그 상태를 여는 손과 한 자리).
    public var states: [AppScreenState] = []
    /// 이 SDK 가 모르는 칸.
    public var extra: [String: JSONValue] = [:]

    /// 빈 값 — 칸은 하나씩 채운다.
    public init() {}
    public init(appScreens: [String], entryWords: [EntryWord], entryHands: [String: [String]], planned: [String]) {
        self.appScreens = appScreens; self.entryWords = entryWords; self.entryHands = entryHands; self.planned = planned
    }
    /// 상태 목록까지 — `states` 는 기본값 없이 받는다(위의 손과 겹치지 않게 · 5.x 의 공개 손은 그대로 둔다).
    public init(appScreens: [String], entryWords: [EntryWord], entryHands: [String: [String]], planned: [String], states: [AppScreenState]) {
        self.init(appScreens: appScreens, entryWords: entryWords, entryHands: entryHands, planned: planned)
        self.states = states
    }

    /// 진입 손의 낱말(차례 그대로).
    public var controls: [String] { entryWords.map(\.control) }

    /// 한 화면의 상태들 — 목록의 차례 그대로(첫째가 대표) · 없으면 빈 목록.
    public func states(of screen: String) -> [AppScreenState] { states.filter { $0.screen == screen } }

    enum CodingKeys: String, CodingKey, CaseIterable { case appScreens, entryWords, entryHands, planned, states }
    static let known = Set(CodingKeys.allCases.map(\.rawValue))
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        appScreens = try c.decodeIfPresent([String].self, forKey: .appScreens) ?? []
        entryWords = try c.decodeIfPresent([EntryWord].self, forKey: .entryWords) ?? []
        entryHands = try c.decodeIfPresent([String: [String]].self, forKey: .entryHands) ?? [:]
        planned = try c.decodeIfPresent([String].self, forKey: .planned) ?? []
        states = try c.decodeIfPresent([AppScreenState].self, forKey: .states) ?? []
        extra = try ExtraKeys.decode(from: decoder, known: Self.known)
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(appScreens, forKey: .appScreens); try c.encode(entryWords, forKey: .entryWords); try c.encode(entryHands, forKey: .entryHands)
        try c.encode(planned, forKey: .planned)
        try c.encode(states, forKey: .states)
        try ExtraKeys.encode(extra, to: encoder, known: Self.known)
    }
}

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

// MARK: hello.frames

/// 기기 틀 하나 — 화면을 그 틀의 크기로 그리고(찍기 · 창의 플랫폼 고르기) 편집기의 기기 틀이 씬을 덮는 띠를 잰다.
public struct DeviceFrameInfo: Codable, Equatable, Sendable {
    /// 편집기 기기 틀의 씬 띠 — 틀 이름과 그 기기에서 씬 그림을 덮는 띠.
    public struct SceneBand: Codable, Equatable, Sendable {
        public var name: String
        /// 덮는 띠(pt) — nil 이면 크롬 층이 그 크기에서 낸 덮는 띠(`LayerReport.cover`)를 쓴다.
        public var bands: Insets?
        public init(name: String, bands: Insets? = nil) { self.name = name; self.bands = bands }
    }
    /// 틀의 낱말(찍기 · 창의 인자 — 프로젝트가 정한다).
    public var id: String = ""
    /// 폼팩터 낱말(`ProjectFormat.FormFactor` — 매니페스트 `platforms` · IA 플랫폼 칸과 한 벌).
    public var platform: String = ""
    /// 사람이 읽는 이름.
    public var name: String = ""
    /// 기호(SF Symbol 이름).
    public var symbol: String = ""
    public var size = Size(w: 0, h: 0)
    /// 디스플레이 코너(pt).
    public var corner: Double = 0
    /// 안전영역 위 · 아래(pt) — 없는 기기(맥 창)는 0.
    public var safeTop: Double = 0
    public var safeBottom: Double = 0
    /// 편집기 기기 틀이면 그 씬 띠 — nil 이면 편집기 틀이 아니다.
    public var scene: SceneBand?
    /// 이 SDK 가 모르는 칸.
    public var extra: [String: JSONValue] = [:]

    /// 빈 틀 — 칸은 하나씩 채운다.
    public init() {}
    public init(id: String, platform: String, name: String, symbol: String, size: Size, corner: Double, safeTop: Double, safeBottom: Double,
                scene: SceneBand? = nil) {
        self.id = id; self.platform = platform; self.name = name; self.symbol = symbol; self.size = size; self.corner = corner
        self.safeTop = safeTop; self.safeBottom = safeBottom; self.scene = scene
    }

    /// 폼팩터 — 낱말 그대로(열린 꼴 · 아는 것인지는 `FormFactor.known` 과 견준다) · 낱말이 비었으면 nil.
    public var formFactor: FormFactor? { platform.isEmpty ? nil : FormFactor(rawValue: platform) }

    enum CodingKeys: String, CodingKey, CaseIterable { case id, platform, name, symbol, size, corner, safeTop, safeBottom, scene }
    static let known = Set(CodingKeys.allCases.map(\.rawValue))
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? ""
        platform = try c.decodeIfPresent(String.self, forKey: .platform) ?? ""
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        symbol = try c.decodeIfPresent(String.self, forKey: .symbol) ?? ""
        size = try c.decodeIfPresent(Size.self, forKey: .size) ?? Size(w: 0, h: 0)
        corner = try c.decodeIfPresent(Double.self, forKey: .corner) ?? 0
        safeTop = try c.decodeIfPresent(Double.self, forKey: .safeTop) ?? 0
        safeBottom = try c.decodeIfPresent(Double.self, forKey: .safeBottom) ?? 0
        scene = try c.decodeIfPresent(SceneBand.self, forKey: .scene)
        extra = try ExtraKeys.decode(from: decoder, known: Self.known)
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id); try c.encode(platform, forKey: .platform); try c.encode(name, forKey: .name); try c.encode(symbol, forKey: .symbol)
        try c.encode(size, forKey: .size); try c.encode(corner, forKey: .corner); try c.encode(safeTop, forKey: .safeTop); try c.encode(safeBottom, forKey: .safeBottom)
        try c.encodeIfPresent(scene, forKey: .scene)
        try ExtraKeys.encode(extra, to: encoder, known: Self.known)
    }
}

// MARK: hello.tokensBuilt

/// 빌드된 표 요약 — 호스트가 굳혀 든 토큰 값(스케일 · 간격 역할 · 색 역할 × 테마 · 테마 이름). 엔진이 실행 시점에 읽은 정본(`SoTScaleProvider` ·
/// `SoTColorProvider`)으로 같은 꼴을 세워(`init(scales:layout:colors:)`) 맞대면(`differs`) 「재빌드 필요」 판정이 엔진 쪽 한 벌로 선다.
public struct BuiltTokens: Codable, Equatable, Sendable {
    /// 색 역할 하나 — 이름 · 테마 → hex(`HexColor.hex`).
    public struct Role: Codable, Hashable, Sendable {
        public var name: String
        public var values: [String: String]
        public init(name: String, values: [String: String]) { self.name = name; self.values = values }
    }
    /// 스케일 종류(`ScaleKind` 낱말) → 단들(공급자의 차례 그대로). 줄에는 단마다 이름 · pt 만 실린다(쓰임 · Apple 대응은 싣지 않는다 — 읽으면 빈 쓰임).
    public var scales: [String: [ScaleEntry]]
    /// 간격 역할(이름 차례 · 줄에는 이름 · pt 만).
    public var layout: [ScaleEntry]
    /// 색 역할(공급자의 차례 그대로).
    public var colors: [Role]
    /// 테마 이름.
    public var themes: [String]

    public init(scales: [String: [ScaleEntry]], layout: [ScaleEntry], colors: [Role], themes: [String]) {
        self.scales = scales; self.layout = layout; self.colors = colors; self.themes = themes
    }

    /// 공급자 둘 + 간격 역할에서 — 호스트는 빌드된 표로 · 엔진은 정본 읽개로 같은 꼴을 세운다(간격 역할은 이름 차례로 세운다).
    public init(scales: any ScaleTokenProvider, layout: [ScaleEntry], colors: any ColorTokenProvider) {
        self.scales = Dictionary(uniqueKeysWithValues: ScaleKind.known.map { k in (k.rawValue, scales.entries(k).map { ScaleEntry(name: $0.name, pt: $0.pt) }) })
        self.layout = layout.sorted { $0.name < $1.name }.map { ScaleEntry(name: $0.name, pt: $0.pt) }
        self.colors = colors.entries().map { e in Role(name: e.name, values: e.values.mapValues(\.hex)) }
        self.themes = colors.themes().map(\.name)
    }

    /// 줄 꼴 — 단 한 칸은 이름 · pt 두 칸(`ScaleEntry` 의 쓰임 · Apple 대응은 요약의 몫이 아니다 · 읽으면 비어 선다).
    private struct Step: Codable { var name: String; var pt: Double }
    enum CodingKeys: String, CodingKey { case scales, layout, colors, themes }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let entry = { (s: Step) in ScaleEntry(name: s.name, pt: CGFloat(s.pt)) }
        scales = try c.decode([String: [Step]].self, forKey: .scales).mapValues { $0.map(entry) }
        layout = try c.decode([Step].self, forKey: .layout).map(entry)
        colors = try c.decode([Role].self, forKey: .colors)
        themes = try c.decode([String].self, forKey: .themes)
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        let step = { (e: ScaleEntry) in Step(name: e.name, pt: Double(e.pt)) }
        try c.encode(scales.mapValues { $0.map(step) }, forKey: .scales)
        try c.encode(layout.map(step), forKey: .layout)
        try c.encode(colors, forKey: .colors)
        try c.encode(themes, forKey: .themes)
    }

    /// 두 요약이 다른가 — 스케일 종류마다 단의 차례 · 이름 · pt, 간격 역할, 색 역할의 차례 · 테마 값이 하나라도 다르면 참 · 테마 이름은 집합으로 맞댄다
    /// (정본 읽개는 light · dark 를 앞에 세우고 생성 표는 파일 차례라 차례 비교면 늘 「다르다」가 된다).
    public func differs(from other: BuiltTokens) -> Bool {
        let kinds = Set(scales.keys).union(other.scales.keys)
        if kinds.contains(where: { (scales[$0] ?? []) != (other.scales[$0] ?? []) }) { return true }
        return layout != other.layout || colors != other.colors || themes.sorted() != other.themes.sorted()
    }
}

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

// MARK: frame.layers[].data — 콜아웃

/// 콜아웃 층의 **푼 값** — 프로젝트의 콜아웃 안(Style 값)을 호스트가 이번 장의 테마로 푼 것(치수 pt · 색 `#rrggbb[aa]`). 콜아웃은 태그 꼴이다 —
/// 글 한 줄을 든 판 · 판 왼쪽의 촉 · 짚은 자리의 끝 점 · 판을 위로 올린 자리에서 끝 점과 촉을 잇는 선. 카드는 씬을 읽어 서므로 엔진(씬 미리보기)이 그리고,
/// 이 값으로 렌더 코어의 콜아웃 값을 칸 대 칸 짓는다(자리 고르기 · 겹침 판정은 엔진의 규칙이다 — 이 꼴에 들지 않는다). 호스트는 층 보고(`LayerReport.data`)로 낸다.
/// 꼴은 프로토콜 판의 지문에 든다 — 칸이 바뀌면 프로토콜 판을 올린다.
public struct CalloutValues: Codable, Equatable, Sendable {
    /// 이 꼴의 판 — 자료에 `v` 칸으로 실린다. 읽는 손은 이 판만 읽는다(다른 판 · 판 칸 없는 자료는 콜아웃 값이 아니다).
    public static let formatVersion = 2
    /// 판 바탕 색 · 글 색 · 테두리 · 선 · 끝 점의 한 색.
    public var panelColor: String = "", textColor: String = "", lineColor: String = ""
    /// 글자 크기(숫자 높이) · 판 안쪽 여백(폭 = 좌우 · 높이 = 위아래 — 판 높이 = 글자 + 위아래 × 2).
    public var textSize: Double = 0
    public var padding = Size(w: 0, h: 0)
    /// 판 모서리 둥글기(판 높이의 반까지 — 반이면 알약 꼴) · 테두리 두께(판 바깥).
    public var cornerRadius: Double = 0, borderWidth: Double = 0
    /// 말줄임 — 글이 이 글자 수를 넘으면 줄인다(0 = 줄이지 않음).
    public var maxCharacters: Int = 0
    /// 촉 — 판 왼쪽 삼각의 길이(밑변은 둥근 모서리 사이의 곧은 변).
    public var tipLength: Double = 0
    /// 선 — 끝 점과 촉을 잇는 선의 두께.
    public var lineWidth: Double = 0
    /// 끝 점 — 짚은 자리의 점 지름.
    public var dotDiameter: Double = 0
    /// 화면 가장자리 · 크롬에서 판이 비켜서는 최소 거리.
    public var edgeInset: Double = 0
    /// 짚은 자리 — 그림 폭 · 높이의 비율(0…1). 프로젝트의 콜아웃 표본이 정한 기본(그 자리에서 씬이 무엇을 읽는지는 엔진이 잰다) ·
    /// 엔진이 손으로 옮기면 그 값을 쓴다. nil = 싣지 않음(엔진이 가운데를 짚는다).
    public var anchor: CalloutAnchor?
    /// 이 SDK 가 모르는 칸.
    public var extra: [String: JSONValue] = [:]

    /// 빈 값 — 칸은 하나씩 채운다.
    public init() {}
    public init(panelColor: String, textColor: String, lineColor: String, textSize: Double, padding: Size, cornerRadius: Double, borderWidth: Double,
                maxCharacters: Int, tipLength: Double, lineWidth: Double, dotDiameter: Double, edgeInset: Double, anchor: CalloutAnchor? = nil) {
        self.panelColor = panelColor; self.textColor = textColor; self.lineColor = lineColor
        self.textSize = textSize; self.padding = padding; self.cornerRadius = cornerRadius; self.borderWidth = borderWidth
        self.maxCharacters = maxCharacters; self.tipLength = tipLength; self.lineWidth = lineWidth; self.dotDiameter = dotDiameter
        self.edgeInset = edgeInset; self.anchor = anchor
    }

    enum CodingKeys: String, CodingKey, CaseIterable {
        case version = "v"
        case panelColor, textColor, lineColor, textSize, padding, cornerRadius, borderWidth, maxCharacters, tipLength, lineWidth, dotDiameter
        case edgeInset, anchor
    }
    static let known = Set(CodingKeys.allCases.map(\.rawValue))
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func d(_ k: CodingKeys) throws -> Double { try c.decodeIfPresent(Double.self, forKey: k) ?? 0 }
        func t(_ k: CodingKeys) throws -> String { try c.decodeIfPresent(String.self, forKey: k) ?? "" }
        let v = try c.decodeIfPresent(Int.self, forKey: .version)
        guard v == Self.formatVersion else {
            throw DecodingError.dataCorruptedError(forKey: .version, in: c, debugDescription:
                "콜아웃 값의 판 \(v.map(String.init) ?? "없음") — 이 SDK 는 판 \(Self.formatVersion) 을 읽는다")
        }
        panelColor = try t(.panelColor); textColor = try t(.textColor); lineColor = try t(.lineColor)
        textSize = try d(.textSize); padding = try c.decodeIfPresent(Size.self, forKey: .padding) ?? Size(w: 0, h: 0)
        cornerRadius = try d(.cornerRadius); borderWidth = try d(.borderWidth)
        maxCharacters = try c.decodeIfPresent(Int.self, forKey: .maxCharacters) ?? 0
        tipLength = try d(.tipLength); lineWidth = try d(.lineWidth); dotDiameter = try d(.dotDiameter); edgeInset = try d(.edgeInset)
        anchor = try c.decodeIfPresent(CalloutAnchor.self, forKey: .anchor)
        extra = try ExtraKeys.decode(from: decoder, known: Self.known)
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(Self.formatVersion, forKey: .version)
        try c.encode(panelColor, forKey: .panelColor); try c.encode(textColor, forKey: .textColor); try c.encode(lineColor, forKey: .lineColor)
        try c.encode(textSize, forKey: .textSize); try c.encode(padding, forKey: .padding)
        try c.encode(cornerRadius, forKey: .cornerRadius); try c.encode(borderWidth, forKey: .borderWidth); try c.encode(maxCharacters, forKey: .maxCharacters)
        try c.encode(tipLength, forKey: .tipLength); try c.encode(lineWidth, forKey: .lineWidth); try c.encode(dotDiameter, forKey: .dotDiameter)
        try c.encode(edgeInset, forKey: .edgeInset)
        try c.encodeIfPresent(anchor, forKey: .anchor)
        try ExtraKeys.encode(extra, to: encoder, known: Self.known)
    }

    /// 층 보고의 자료(JSON) — `LayerReport.data` · 판 칸 `v` 를 싣는다.
    public func data() throws -> JSONValue { try JSONValue.from(self) }
    /// 층 보고의 자료에서 — 판 칸 `v` 가 `formatVersion` 이 아니면 던진다.
    public init(data: JSONValue) throws { self = try data.decode(CalloutValues.self) }
}

/// 콜아웃의 짚은 자리 — 그림 폭 · 높이의 비율(0…1). 전송 계약은 비율 두 수만 싣는다(그림 안의 자리로 푸는 손은 받는 쪽의 것).
public struct CalloutAnchor: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double
    public init(x: Double, y: Double) { self.x = x; self.y = y }
}

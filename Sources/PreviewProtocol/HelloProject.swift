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

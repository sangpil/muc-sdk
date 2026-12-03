import DesignTokens
import Foundation
import PreviewProtocol
import ProjectFormat
import Testing

// hello 의 프로젝트 데이터 — 칸이 왕복하고 · 없으면 nil ·
// 프로젝트 데이터 꼴 안의 칸은 모두 선택(빠지면 기본값 · 모르는 칸은 보존) · 빌드된 표 요약의 맞대기 · 구성 서술의 꼴 재기(모르는 종류는 재지 않는다) ·
// 콜아웃 푼 값의 층 자료 왕복(판 칸 `v` — 없으면 1).

@Suite struct HelloProjectTests {
    static let schema = StyleSchema(screen: "s", elements: [], fields: [], defaults: [:])
    static let ia = IAInfo(appScreens: ["home"], entryWords: [.init(control: "plus", label: "＋"), .init(control: "more", label: "⋯")],
                           entryHands: ["home": ["plus"]], planned: ["later"])
    static let frames = [DeviceFrameInfo(id: "phone", platform: "iphone", name: "Phone 390×844", symbol: "iphone", size: Size(w: 390, h: 844),
                                         corner: 47, safeTop: 47, safeBottom: 34, scene: .init(name: "Phone 390×844")),
                         DeviceFrameInfo(id: "pad-portrait", platform: "ipad", name: "Pad", symbol: "ipad", size: Size(w: 820, h: 1180),
                                         corner: 18, safeTop: 24, safeBottom: 20)]
    static let built = BuiltTokens(scales: ["space": [.init(name: "md", pt: 8)]], layout: [.init(name: "gap-wide", pt: 10)],
                                   colors: [.init(name: "bg", values: ["light": "#ffffff", "dark": "#000000"])], themes: ["light", "dark"])

    static func hello() -> Hello {
        Hello(role: .host, protocolVersion: PreviewProtocolVersion.current, pid: 1, name: "host",
              screens: [ScreenInfo(name: "home", states: ["normal"], style: schema, fixtureColorUsage: ["chip-mint": 2])],
              layers: [LayerInfo(name: "chrome", style: schema, composition: LayerComposition(nodeKeys: [.init(key: "chrome", label: "구성")],
                                                                                              fields: [.init(key: "bottom", kind: .bool, label: "아래")]))],
              formats: [.rgba8sRGB], ia: ia, frames: frames, tokensBuilt: built)
    }

    @Test func theProjectDataRoundTripsAndIsOptional() throws {
        let h = Self.hello()
        let line = try Framing.header(.hello(h))
        #expect(try JSONDecoder().decode(Message.self, from: line) == .hello(h))
        #expect(h.ia?.controls == ["plus", "more"])
        #expect(h.frames?.first?.formFactor == .iphone)
        #expect(h.frames?.last?.scene == nil, "편집기 틀이 아닌 틀")
        // 프로젝트 데이터가 없는 호스트 — 칸이 없으면 nil
        let bare = try JSONDecoder().decode(Message.self, from: Data(#"{"type":"hello","role":"host","protocolVersion":2,"pid":1,"name":"h","screens":[{"name":"a","states":["n"],"style":{"screen":"a","elements":[],"fields":[],"defaults":{}}}],"layers":[{"name":"c","style":{"screen":"c","elements":[],"fields":[],"defaults":{}}}]}"#.utf8))
        guard case .hello(let b) = bare else { Issue.record("hello 가 아니다"); return }
        #expect(b.ia == nil && b.frames == nil && b.tokensBuilt == nil)
        #expect(b.screens?.first?.fixtureColorUsage == nil && b.layers?.first?.composition == nil)
    }

    @Test func builtTokensDifferOnlyWhenAValueOrderOrThemeSetDiffers() {
        let a = Self.built
        var b = a
        b.themes = ["dark", "light"]
        #expect(!a.differs(from: b), "테마 이름은 집합으로")
        b.colors[0].values["dark"] = "#111111"
        #expect(a.differs(from: b))
        var c = a
        c.scales["radius"] = []
        #expect(!a.differs(from: c), "없는 종류 = 빈 단")
        c.layout = [.init(name: "gap-wide", pt: 13)]
        #expect(a.differs(from: c))
    }

    @Test func builtTokensFromProviders() {
        struct Scales: ScaleTokenProvider {
            func entries(_ kind: ScaleKind) -> [ScaleEntry] { kind == .space ? [ScaleEntry(name: "md", pt: 8)] : [] }
        }
        struct Colors: ColorTokenProvider {
            func themes() -> [ThemeInfo] { [ThemeInfo(name: "light", base: .light), ThemeInfo(name: "dark", base: .dark)] }
            func entries() -> [ColorEntry] { [ColorEntry(name: "bg", values: ["light": HexColor(rgb: 0xFFFFFF), "dark": HexColor(rgb: 0)])] }
        }
        let t = BuiltTokens(scales: Scales(), layout: [ScaleEntry(name: "gap-wide", pt: 10), ScaleEntry(name: "gap-narrow", pt: 5)], colors: Colors())
        #expect(t.scales["space"] == [.init(name: "md", pt: 8)])
        #expect(t.scales["radius"] == [] && t.scales.count == ScaleKind.known.count)
        #expect(t.layout.map(\.name) == ["gap-narrow", "gap-wide"], "간격 역할은 이름 차례")
        #expect(t.colors == Self.built.colors && t.themes == Self.built.themes)
        #expect(t.differs(from: Self.built), "간격 역할 하나가 더 있다")
        var same = Self.built; same.layout = t.layout
        #expect(!t.differs(from: same), "없는 스케일 종류 = 빈 단 · 나머지가 같으면 같다")
    }

    @Test func compositionKindsAcceptTheirJSONShape() {
        #expect(CompositionField.Kind.bool.accepts(true) && !CompositionField.Kind.bool.accepts("x"))
        for k in [CompositionField.Kind.text, .symbol, .choice, .slot] { #expect(k.accepts("x") && !k.accepts(1)) }
        for k in [CompositionField.Kind.symbols, .subset] { #expect(k.accepts(["a", "b"]) && !k.accepts([1]) && !k.accepts("a")) }
        #expect(CompositionField.Kind.labels.accepts(["a": "이름"]) && !CompositionField.Kind.labels.accepts(["a": 1]))
        let fields = [CompositionField(key: "bottom", kind: .bool, label: "아래"), CompositionField(key: "tools", kind: .symbols, label: "도구")]
        #expect(LayerComposition.problems(["bottom": false, "tools": ["plus"], "other": 3], fields: fields).isEmpty, "서술 밖 칸은 재지 않는다")
        #expect(LayerComposition.problems(["bottom": .null], fields: fields).isEmpty, "널 = 비운 칸")
        #expect(LayerComposition.problems(["bottom": "yes"], fields: fields) == ["bottom — bool 꼴이 아니다"])
        #expect(LayerComposition.problems("x", fields: fields) == ["구성이 객체가 아니다"])
        // 열린 종류 — 프로젝트가 서술로 더한 종류는 글자 그대로 들고 꼴은 재지 않는다
        let gauge = CompositionField.Kind(rawValue: "gauge")
        #expect(gauge.accepts(3) && gauge.accepts("x") && !CompositionField.Kind.known.contains(gauge))
        let wire = try? JSONEncoder().encode(CompositionField(key: "level", kind: gauge, label: "수위"))
        #expect(wire.flatMap { try? JSONDecoder().decode(CompositionField.self, from: $0) }?.kind == gauge)
    }

    /// 구성 칸의 「앱이 읽나」 · 조각의 표식 — 왕복 · 밝히지 않은 칸은 nil 이고 줄에 쓰지 않는다(옛 서술과 같은 바이트) · 거짓도 값이다(모름과 다르다).
    @Test func appReadsAndSnapAreOptionalCells() throws {
        let read = CompositionField(key: "bottom", kind: .bool, label: "아래", appReads: true, snap: "bar.tab")
        let preview = CompositionField(key: "top", kind: .choice, label: "위", appReads: false)
        let unknown = CompositionField(key: "tools", kind: .symbols, label: "도구")
        for f in [read, preview, unknown] { #expect(try JSONDecoder().decode(CompositionField.self, from: JSONEncoder().encode(f)) == f) }
        #expect(read.appReads == true && preview.appReads == false && unknown.appReads == nil)
        let line = String(decoding: try JSONEncoder().encode(unknown), as: UTF8.self)
        #expect(!line.contains("appReads") && !line.contains("snap"), "밝히지 않은 칸은 쓰지 않는다")
        let old = try JSONDecoder().decode(CompositionField.self, from: Data(#"{"key":"top","kind":"choice","label":"위"}"#.utf8))
        #expect(old.appReads == nil && old.snap == nil, "옛 서술은 모름")
        #expect(String(decoding: try JSONEncoder().encode(preview), as: UTF8.self).contains(#""appReads":false"#), "거짓은 쓴다")
    }

    /// 조각의 표식 — 앞머리와 같거나 `.` 로 이어진 id 만 그 칸의 조각이다(`bar.tab` 은 `bar.tabs` 를 갖지 않는다) · 표식이 없거나 빈 칸은 아무것도 갖지 않는다.
    @Test func aFieldOwnsTheElementsUnderItsSnap() {
        let f = CompositionField(key: "bottom", kind: .bool, label: "아래", appReads: nil, snap: "bar.tab")
        #expect(f.owns(element: "bar.tab") && f.owns(element: "bar.tab.plants"))
        #expect(!f.owns(element: "bar.tabs") && !f.owns(element: "bar.ta") && !f.owns(element: "x.bar.tab"))
        #expect(!CompositionField(key: "a", kind: .bool, label: "a").owns(element: "bar.tab"))
        #expect(!CompositionField(key: "a", kind: .bool, label: "a", appReads: nil, snap: "").owns(element: "bar.tab"))
        // 글자 경계 — 결합 부호가 붙은 글자는 경계가 아니다 · 정규화 꼴만 다른 표식은 같은 조각을 갖는다(칸의 `==` 와 같은 셈)
        let accent = CompositionField(key: "a", kind: .bool, label: "a", appReads: nil, snap: "e")
        #expect(!accent.owns(element: "e\u{301}") && !accent.owns(element: "e\u{301}.title") && accent.owns(element: "e.x") && !accent.owns(element: "e.\u{301}"), "경계의 점에 결합 부호가 붙으면 경계가 아니다")
        let composed = CompositionField(key: "a", kind: .bool, label: "a", appReads: nil, snap: "\u{E9}")
        let decomposed = CompositionField(key: "a", kind: .bool, label: "a", appReads: nil, snap: "e\u{301}")
        #expect(composed == decomposed)
        for id in ["\u{E9}.title", "e\u{301}.title"] { #expect(composed.owns(element: id) && decomposed.owns(element: id), "\(id)") }
    }

    /// 상태의 시안(판 13) — 왕복 · 적지 않으면 줄에 쓰지 않는다 · 시안 자리 글자(`<상태>=<시안>`)를 짓고 푼다 · 모르는 칸은 시안에서도 보존.
    @Test func statesCarryVariantsAndSites() throws {
        let s = AppScreenState(screen: "me", id: "edit", label: "꾸미기", source: "Me.swift",
                               variants: [AppScreenVariant(id: "now", label: "지금"), AppScreenVariant(id: "one-bar", label: "막대 하나", source: "MeOneBar.swift")])
        let back = try JSONDecoder().decode(AppScreenState.self, from: JSONEncoder().encode(s))
        #expect(back == s)
        #expect(back.variant("one-bar")?.source == "MeOneBar.swift")
        let plain = AppScreenState(screen: "me", id: "main", label: "대표")
        #expect(!String(decoding: try JSONEncoder().encode(plain), as: UTF8.self).contains("variants"))
        #expect(AppScreenState.site(state: "edit", variant: "one-bar") == "edit=one-bar")
        #expect(AppScreenState.site(state: "edit", variant: nil) == "edit")
        #expect(AppScreenState.split(site: "edit=one-bar") == ("edit", "one-bar"))
        #expect(AppScreenState.split(site: "edit") == ("edit", nil))
        #expect(AppScreenState.split(site: "edit=") == ("edit", nil))
        let extra = try JSONDecoder().decode(AppScreenVariant.self, from: Data(#"{"id":"a","label":"A","later":1}"#.utf8))
        #expect(extra.extra["later"] != nil)
        #expect(String(decoding: try JSONEncoder().encode(extra), as: UTF8.self).contains("later"))
    }

    /// 자기 검사의 글자 규칙 · 예약어 · 시안(판 13) — 상태 · 시안 id 는 영소문자 · 숫자 · - · 예약어(테마 · 기기 종류) · 화면 id 의 = · 빈 시안 목록 · 겹친 시안 · 뿌리 밖 시안 소스.
    @Test func problemsGuardIDsAndVariants() {
        #expect(AppScreenState.problems([AppScreenState(screen: "me", id: "main", label: "대표",
                                                        variants: [AppScreenVariant(id: "now", label: "지금"), AppScreenVariant(id: "b-2", label: "둘")])]) == [])
        let bad = AppScreenState.problems([
            AppScreenState(screen: "me", id: "Main", label: "대문자"),
            AppScreenState(screen: "me", id: "dark", label: "예약어"),
            AppScreenState(screen: "a=b", id: "x", label: "화면에 ="),
            AppScreenState(screen: "me", id: "v", label: "빈 시안", variants: []),
            AppScreenState(screen: "me", id: "w", label: "겹친 시안", variants: [AppScreenVariant(id: "a", label: "A"), AppScreenVariant(id: "a", label: "B")]),
            AppScreenState(screen: "me", id: "y", label: "시안 글자", variants: [AppScreenVariant(id: "a.b", label: "점", source: "/abs.swift")]),
        ])
        #expect(bad.contains { $0.hasPrefix("me#Main") && $0.contains("영소문자") })
        #expect(bad.contains { $0.hasPrefix("me#dark") && $0.contains("예약어") })
        #expect(bad.contains { $0.hasPrefix("a=b#x") && $0.contains("=") })
        #expect(bad.contains { $0.hasPrefix("me#v") && $0.contains("비었다") })
        #expect(bad.contains { $0.hasPrefix("me#w=a") && $0.contains("겹친 시안") })
        #expect(bad.contains { $0.hasPrefix("me#y=a.b") && $0.contains("영소문자") })
        #expect(bad.contains { $0.hasPrefix("me#y=a.b") && $0.contains("상대 경로") })
        #expect(AppScreenState.reservedIDs == ["light", "dark", "iphone", "ipad", "mac"])
    }

    /// 등록부 화면의 소스(판 13) — 왕복 · 적지 않으면 줄에 쓰지 않는다.
    @Test func screensCarryAnOptionalSource() throws {
        let schema = StyleSchema(screen: "s", elements: [], fields: [], defaults: [:])
        let s = ScreenInfo(name: "page", states: ["normal"], style: schema, source: "Print/Page.swift")
        #expect(try JSONDecoder().decode(ScreenInfo.self, from: JSONEncoder().encode(s)) == s)
        #expect(!String(decoding: try JSONEncoder().encode(ScreenInfo(name: "page", states: [], style: schema)), as: UTF8.self).contains("source"))
    }

    /// 태그 꼴의 푼 값 — 층 보고의 자료로 왕복 · 판 칸 `v` 를 싣는다 · 판 칸 말고는 빠진 칸 = 기본값 · 모르는 칸은 보존해 되쓴다 ·
    /// 판 칸이 없거나 다른 자료는 콜아웃 값이 아니다(층 보고를 훑어 콜아웃 값을 찾는 손이 다른 층의 자료를 잡지 않게).
    @Test func calloutValuesRideTheLayerReport() throws {
        let v = CalloutValues(panelColor: "#ffffff", textColor: "#203040", lineColor: "#203040", textSize: 12, padding: Size(w: 14, h: 10),
                              cornerRadius: 0, borderWidth: 1, maxCharacters: 16, tipLength: 16, lineWidth: 1.5, dotDiameter: 6, edgeInset: 10)
        let report = LayerReport(name: "callout", elements: [], data: try v.data())
        #expect(try CalloutValues(data: try #require(report.data)) == v)
        guard case .object(let o) = try v.data() else { Issue.record("객체가 아니다"); return }
        #expect(o["v"] == .number(Double(CalloutValues.formatVersion)), "판 칸을 싣는다")
        #expect(Set(o.keys) == ["v", "panelColor", "textColor", "lineColor", "textSize", "padding", "cornerRadius", "borderWidth", "maxCharacters",
                                "tipLength", "lineWidth", "dotDiameter", "edgeInset"], "태그 꼴의 칸 — 짚은 자리는 실을 때만")
        let thin = try CalloutValues(data: ["v": 2, "panelColor": "#fff", "glow": 2])
        #expect(thin.panelColor == "#fff" && thin.borderWidth == 0 && thin.maxCharacters == 0 && thin.extra == ["glow": 2])
        guard case .object(let back) = try thin.data() else { Issue.record("객체가 아니다"); return }
        #expect(back["glow"] == 2)
        #expect(throws: DecodingError.self, "판 칸 없음") { try CalloutValues(data: ["panelColor": "#fff"]) }
        #expect(throws: DecodingError.self, "카드 꼴(판 1)") { try CalloutValues(data: ["v": 1, "surface": "#fff"]) }
        #expect(throws: DecodingError.self, "더 새 판") { try CalloutValues(data: ["v": 3, "panelColor": "#fff"]) }
        #expect(throws: DecodingError.self, "판 칸이 정수가 아님") { try CalloutValues(data: ["v": "2", "panelColor": "#fff"]) }
        #expect(throws: DecodingError.self, "판 칸이 소수") { try CalloutValues(data: ["v": .number(2.5)]) }
    }

    /// 프로젝트 데이터 꼴 안의 칸은 모두 선택 — 빠지면 기본값 · 모르는 칸은 들고 되쓴다(필수 칸으로 얼리지 않는다).
    @Test func projectDataCellsAreOptionalAndKeepUnknownCells() throws {
        let ia = try JSONDecoder().decode(IAInfo.self, from: Data(#"{"appScreens":["home"],"tabs":3}"#.utf8))
        #expect(ia.appScreens == ["home"] && ia.entryWords.isEmpty && ia.extra == ["tabs": 3])
        #expect(try JSONValue.from(ia) == ["appScreens": ["home"], "entryWords": [], "entryHands": [:], "planned": [], "states": [], "tabs": 3])
        let mac = try JSONDecoder().decode(DeviceFrameInfo.self, from: Data(#"{"id":"desk","platform":"mac","size":{"w":1280,"h":800},"titleBar":28}"#.utf8))
        #expect(mac.formFactor == .mac && mac.safeTop == 0 && mac.corner == 0 && mac.extra == ["titleBar": 28], "안전영역 없는 틀(맥 창)도 선다")
        #expect(try JSONDecoder().decode(DeviceFrameInfo.self, from: JSONEncoder().encode(mac)) == mac)
        #expect(DeviceFrameInfo().formFactor == nil, "낱말이 비면 폼팩터 없음")
        #expect(DeviceFrameInfo(id: "v", platform: "vision", name: "V", symbol: "v", size: Size(w: 1, h: 1), corner: 0, safeTop: 0, safeBottom: 0)
                    .formFactor?.rawValue == "vision", "모르는 폼팩터도 낱말 그대로")
    }

    /// 짚은 자리(선택 칸) — 실으면 왕복 · 싣지 않은 보고는 nil 로 읽힌다 · 그림 한 장 안의 점.
    @Test func calloutAnchorIsAnOptionalFieldOfTheValues() throws {
        let base = CalloutValues(panelColor: "#ffffff", textColor: "#000000", lineColor: "#000000", textSize: 12, padding: Size(w: 14, h: 10),
                                 cornerRadius: 6, borderWidth: 1, maxCharacters: 12, tipLength: 16, lineWidth: 1.5, dotDiameter: 6, edgeInset: 10)
        var with = base
        with.anchor = CalloutAnchor(x: 0.25, y: 0.75)
        #expect(try CalloutValues(data: try with.data()) == with)
        guard case .object(var o) = try base.data() else { Issue.record("객체가 아니다"); return }
        #expect(o["anchor"] == nil, "없으면 싣지 않는다")
        o["anchor"] = nil
        #expect(try CalloutValues(data: .object(o)).anchor == nil)
    }

    /// 상태 목록(선택 칸) — 왕복 · 화면마다 차례(첫째가 대표) · 빠진 칸은 기본(대표 · 화면 전체) · 모르는 낱말 · 칸 보존 · 문제 재기.
    @Test func appScreenStatesRoundTripAndReadInOrder() throws {
        let list = [AppScreenState(screen: "home", id: "main", label: "대표", source: "Sources/Home.swift"),
                    AppScreenState(screen: "home", id: "empty", label: "빈", kind: .empty, data: "none", source: "Sources/Home.swift"),
                    AppScreenState(screen: "add", id: "main", label: "대표", present: .sheet)]
        let ia = IAInfo(appScreens: ["home", "add"], entryWords: [], entryHands: [:], planned: [], states: list)
        let back = try JSONDecoder().decode(IAInfo.self, from: JSONEncoder().encode(ia))
        #expect(back == ia)
        #expect(back.states(of: "home").map(\.id) == ["main", "empty"] && back.states(of: "gone").isEmpty)
        #expect(list[1].key == "home#empty")
        // 칸이 빠진 상태 — 대표 · 화면 전체 · 데이터 · 소스 없음 · 모르는 낱말과 칸은 그대로
        let thin = try JSONDecoder().decode(AppScreenState.self, from: Data(#"{"screen":"a","id":"x","present":"popover","note":1}"#.utf8))
        #expect(thin.kind == .main && thin.present.rawValue == "popover" && thin.data == nil && thin.source == nil && thin.extra == ["note": 1])
        #expect(try JSONDecoder().decode(AppScreenState.self, from: JSONEncoder().encode(thin)) == thin)
        // 칸이 없는 IA 낱말 — 빈 목록
        #expect(try JSONDecoder().decode(IAInfo.self, from: Data("{}".utf8)).states.isEmpty)
    }

    @Test func appScreenStateProblemsNameEachMistake() {
        #expect(AppScreenState.problems([]).isEmpty)
        let ok = [AppScreenState(screen: "a", id: "main", label: "", source: "S/A.swift"), AppScreenState(screen: "a", id: "empty", label: "", source: "S/A.swift")]
        #expect(AppScreenState.problems(ok).isEmpty)
        let bad = [AppScreenState(screen: "", id: "x", label: ""), AppScreenState(screen: "a", id: "", label: ""),
                   AppScreenState(screen: "a", id: "m", label: ""), AppScreenState(screen: "a", id: "m", label: ""),
                   AppScreenState(screen: "b", id: "x#y", label: ""),
                   AppScreenState(screen: "c", id: "m", label: "", source: "/abs.swift"),
                   AppScreenState(screen: "d", id: "m", label: "", source: "D.swift"), AppScreenState(screen: "d", id: "n", label: "", source: "E.swift"),
                   AppScreenState(screen: "e", id: "m", label: "", source: "x/../../y.swift")]
        let p = AppScreenState.problems(bad)
        #expect(p.count == 8, "\(p)")   // `x#y` 는 # 과 글자 규칙 둘
        #expect(p.contains { $0.contains("겹친 id") } && p.contains { $0.contains("# 을") } && p.contains { $0.contains("다른 source") })
        // 바이트로 잰다 — 결합 글자가 붙은 머리 `/` · 결합 글자 뒤 `..` 토막 · NUL
        for src in ["/\u{0301}abs.swift", "x/../\u{0301}y.swift", "a/..\0/b.swift", "a/\0b.swift"] {
            #expect(AppScreenState.problems([AppScreenState(screen: "s", id: "m", label: "", source: src)]).count == 1, "\(src.debugDescription)")
        }
        #expect(AppScreenState.problems([AppScreenState(screen: "s", id: "m", label: "", source: "a/.../b.swift")]).isEmpty, "`...` 는 토막 이름")
        // 다른 화면의 `#` 든 이름이 합친 열쇠로 겹치지 않는다 — 겹침은 (화면, id) 쌍으로 · `#` 은 제 까닭으로만
        let hash = AppScreenState.problems([AppScreenState(screen: "a#b", id: "c", label: ""), AppScreenState(screen: "a", id: "b#c", label: "")])
        #expect(!hash.contains { $0.contains("겹친 id") } && hash.filter { $0.contains("# 을") }.count == 2, "\(hash)")
        // 결합 글자가 붙어 글자 군집 하나가 된 `#` 도 잰다 — 합친 열쇠가 같은 두 상태
        let fused = AppScreenState.problems([AppScreenState(screen: "a", id: "\u{0301}#\u{0301}", label: ""), AppScreenState(screen: "a#\u{0301}", id: "\u{0301}", label: "")])
        #expect(fused.filter { $0.contains("# 을") }.count == 2, "\(fused)")
    }
}

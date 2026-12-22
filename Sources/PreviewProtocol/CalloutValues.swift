import ProjectFormat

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

import ProjectFormat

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

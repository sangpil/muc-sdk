import DesignTokens
import Foundation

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

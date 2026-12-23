import Foundation
import Testing
import SpokenBase
@testable import SpokenFacts

// 낱말 자원 두 벌 — 이 모듈의 규칙 낱말(`words.json`)과 함께 쓰는 수 낱말(`numbers.json`).

@Suite struct FactWordsTests {
    static var resource: Data { get throws { try Data(contentsOf: #require(FactWords.resourceURL)) } }
    static func object() throws -> [String: Any] { try #require(JSONSerialization.jsonObject(with: resource) as? [String: Any]) }
    static func labels(_ value: Any) -> Set<String> { Set(Mirror(reflecting: value).children.compactMap(\.label)) }

    /// 자원의 칸 = 읽는 쪽의 칸(남는 칸 0 · 빠진 칸은 읽기 실패).
    @Test func everyKeyIsUsed() throws {
        let o = try Self.object(), w = FactWords.shared
        #expect(Set(o.keys) == Self.labels(w))
        #expect(Set(try #require(o["patterns"] as? [String: String]).keys) == Self.labels(w.patterns))
        #expect(Set(try #require(o["people"] as? [String: Any]).keys) == Self.labels(w.people))
    }

    /// 꼴은 모두 정규식으로 서고 풀리지 않은 끼움이 없다.
    @Test func everyPatternCompiles() {
        let w = FactWords.shared
        for p in Mirror(reflecting: w.patterns).children.compactMap({ $0.value as? String }) + w.cadence.map(\.pattern) {
            #expect((try? NSRegularExpression(pattern: p)) != nil, "\(p)")
            #expect(p.range(of: #"\{[A-Za-z]+\}"#, options: .regularExpression) == nil, "\(p)")
        }
    }

    /// 되풀이 꼴은 갈래마다 하나다.
    @Test func cadenceRows() {
        let rows = FactWords.shared.cadence.map(\.cadence)
        #expect(rows.count == SpokenMoney.Cadence.allCases.count)
        #expect(Set(rows) == Set(SpokenMoney.Cadence.allCases))
    }

    /// 목록의 낱말은 겹치지 않는다 — 사람 낱말이면서 이름이 아닌 낱말인 것도 없다.
    @Test func listsAreDisjoint() throws {
        let p = try #require(try Self.object()["people"] as? [String: Any])
        for (key, value) in p {
            guard let list = value as? [String] else { continue }
            #expect(Set(list).count == list.count, "\(key)")
        }
        let w = FactWords.shared.people
        for others in [w.notName, w.modifiers, w.actions] { #expect(w.kin.intersection(others) == []) }
        for part in [w.aside, w.introducers, w.bareKinOnly] { #expect(part.subtracting(w.kin) == []) }
        for letters in [w.nameEnds, w.surnames] { #expect(Dictionary(grouping: letters) { $0 }.filter { $1.count > 1 }.map(\.key) == []) }
    }

    /// 앱의 공개 검사가 예시 글에서 막는 갈래(의료 · 술 · 계절)의 낱말은 문서의 표가 까닭을 적은 것뿐이다 — 늘면 `Docs/SDK.md` 의 표에 줄을 더한다.
    @Test func screenedWords() throws {
        let screened = ["카페", "병원", "약국", "의사", "진료", "치료", "수술", "입원", "검진", "처방", "술", "맥주", "소주", "와인", "담배", "봄", "여름", "가을", "겨울", "명절", "방학", "학기", "일곱"]
        let doc = try String(contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "../../Docs/SDK.md").standardizedFileURL, encoding: .utf8)
        let table = doc.components(separatedBy: "| 낱말 | 자리 | 까닭 |").dropFirst().first?.components(separatedBy: "\n\n").first ?? ""
        for (file, url) in [("words.json", FactWords.resourceURL), ("numbers.json", NumberWords.resourceURL)] {
            let words = try String(contentsOf: #require(url), encoding: .utf8)
            let rows = table.split(separator: "\n").filter { $0.contains("`\(file)`") }.map { $0.split(separator: "|").first.map(String.init) ?? "" }
            let listed = Set(rows.flatMap { $0.matches(of: /「([^」]+)」/).map { String($0.1) } })
            #expect(!listed.isEmpty && listed == Set(screened.filter(words.contains)), "\(file)")
        }
    }
}

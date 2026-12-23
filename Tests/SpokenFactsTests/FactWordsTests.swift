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
        for p in Mirror(reflecting: w.patterns).children.compactMap({ $0.value as? String }) + w.acts.map(\.pattern) + w.cadence.map(\.pattern) {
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

    /// 돈이 움직인 일의 꼴은 갈래마다 하나다. 겹쳐 맞으면 앞선 갈래가 이기니 하지 않은 일이 맨 앞이고(「안 샀다」), 빌려줬다 · 돌려줬다는 줬다보다, 돌려받았다는 받았다보다 앞이다.
    @Test func actRows() throws {
        let rows = FactWords.shared.acts.map(\.act)
        #expect(rows.count == Act.allCases.count && Set(rows) == Set(Act.allCases))
        #expect(rows.first == .idle)
        for (sooner, later) in [(Act.lend, Act.give), (.repay, .give), (.discount, .give), (.regain, .take), (.lend, .borrow)] {
            #expect(try #require(rows.firstIndex(of: sooner)) < #require(rows.firstIndex(of: later)), "\(sooner) \(later)")
        }
    }

    /// 소리 나는 대로 적은 돈은 글자 수가 같은 본말로 바꾼다 — 글자의 자리가 밀리지 않는다.
    @Test func slangKeepsItsLength() { for (said, plain) in FactWords.shared.slang { #expect(said.count == plain.count, "\(said)") } }

    /// 목록의 낱말은 겹치지 않는다 — 사람 낱말이면서 이름이 아닌 낱말인 것도 없다.
    @Test func listsAreDisjoint() throws {
        let p = try #require(try Self.object()["people"] as? [String: Any])
        for (key, value) in p {
            guard let list = value as? [String] else { continue }
            #expect(Set(list).count == list.count, "\(key)")
        }
        let w = FactWords.shared.people
        for others in [w.notName, w.modifiers, w.actions] { #expect(w.kin.intersection(others) == []) }
        for others in [w.ranks, w.posts, w.folk] { #expect(w.kin.intersection(others) == []) }
        #expect(w.folk.intersection(w.ranks.union(w.posts).union(w.actions)) == [])
        for part in [w.aside, w.introducers, w.bareKinOnly, w.younger] { #expect(part.subtracting(w.kin) == []) }
        for letters in [w.nameEnds, w.surnames] { #expect(Dictionary(grouping: letters) { $0 }.filter { $1.count > 1 }.map(\.key) == []) }
    }

    /// 흔한 이름은 두 글자이고 한 번씩만 들며, 낱말이기도 한 이름 · 이름이 아닌 낱말 · 사람 낱말과 겹치지 않는다.
    @Test func givenNamesAreNamesOnly() {
        let w = FactWords.shared.people
        #expect(w.givenNames.allSatisfy { $0.key.count == 1 && !$0.value.isEmpty && Set($0.value).count == $0.value.count })
        let names = Set(w.givenNames.flatMap { first, rest in rest.map { first + String($0) } })
        for others in [w.namesToo, w.notName, w.kin, w.ranks, w.posts, w.modifiers, w.actions] { #expect(names.intersection(others) == []) }
        for others in [w.notName, w.kin, w.ranks, w.posts] { #expect(w.namesToo.intersection(others) == []) }
        #expect(w.thingsToo.subtracting(w.namesToo) == [])
        // 땅 이름은 이름이 아닌 낱말에 풀어 든다
        #expect(w.places.allSatisfy { $0.key.count == 1 && Set($0.value).count == $0.value.count })
        #expect(w.places.allSatisfy { first, rest in rest.allSatisfy { w.notName.contains(first + String($0)) } })
    }

    /// 앱의 공개 검사가 예시 글에서 막는 갈래(의료 · 술과 약 · 계절과 명절 · 곳)의 낱말은 문서의 표가 까닭을 적은 것뿐이다 — 늘면 `Docs/SDK.md` 의 표에 줄을 더하고, 앱도 허용 목록을 고쳐야 한다.
    @Test func screenedWords() throws {
        let screened = ["카페", "병원", "약국", "의사", "간호", "진료", "진단", "증상", "치료", "수술", "입원", "검진", "처방", "복용", "알약",
                        "술", "맥주", "소주", "와인", "막걸리", "위스키", "칵테일", "담배", "흡연", "봄", "여름", "가을", "겨울", "명절", "설날", "추석", "연휴", "연말", "새해", "크리스마스", "방학", "학기",
                        "서울", "제주", "DC", "일곱"]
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

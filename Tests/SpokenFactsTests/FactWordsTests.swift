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

    /// 앱의 공개 검사가 예시 글에서 막는 갈래(의료 · 술 · 계절)의 낱말은 문서가 까닭을 적은 넷뿐이다 — 늘면 `Docs/SDK.md` 의 표에 줄을 더한다.
    @Test func screenedWords() throws {
        let screened = ["카페", "병원", "약국", "의사", "진료", "치료", "수술", "입원", "검진", "처방", "술", "맥주", "소주", "와인", "담배", "봄", "여름", "가을", "겨울", "명절", "방학", "학기", "일곱"]
        let words = try #require(String(data: Self.resource, encoding: .utf8))
        #expect(screened.filter(words.contains) == ["카페", "병원", "약국"])
        let numbers = try String(contentsOf: #require(NumberWords.resourceURL), encoding: .utf8)
        #expect(screened.filter(numbers.contains) == ["일곱"])
    }
}

@Suite struct SpokenBaseTests {
    /// 표의 크기와 값 — 줄 하나가 빠지면 빨강.
    @Test func tables() {
        let n = NumberWords.shared
        let sizes: [Int] = [n.nativeCount.count, n.nativeOnes.count, n.nativeTens.count, n.sinoCount.count, n.sinoPlaces.count, n.sinoGroups.count, n.approxCounts.count]
        #expect(sizes == [12, 13, 10, 10, 3, 3, 11])
        #expect(n.approxCounts.values.allSatisfy { $0.count == 2 && $0[0] < $0[1] })
        for table in [n.sinoCount, n.sinoPlaces, n.sinoGroups] { #expect(table.keys.allSatisfy { $0.count == 1 }) }
    }

    /// 1 … 99 는 모두 한 낱말로 읽힌다.
    @Test func everyNative() {
        let n = NumberWords.shared
        var seen = Set(n.nativeOnes.values).union([10])
        for (t, v) in n.nativeTens { for (o, d) in n.nativeOnes where n.native(t + o) == v + d { seen.insert(v + d) }; seen.insert(v) }
        #expect(seen == Set(1...99))
        #expect(n.native("열열") == nil && n.native("") == nil)
    }

    /// 끼움 — 모르는 이름 · 제 자신을 부르는 이름은 읽기 실패 · 표의 꼴이 밖에서 준 꼴을 이긴다.
    @Test func slotsFailLoudly() throws {
        #expect(throws: WordPatterns.Failure.unknownSlot("nope")) { try WordPatterns.fill("a{nope}", from: [:]) }
        #expect(throws: WordPatterns.Failure.cycle("a")) { try WordPatterns.fill("{a}", from: ["a": "x{a}"]) }
        #expect(try WordPatterns.expand(["b": "{c}+", "c": "own"], with: ["c": "given", "d": "z"]) == ["b": "own+", "c": "own"])
        #expect(try WordPatterns.fill(#"\d{1,2}{b}"#, from: ["b": "z"]) == #"\d{1,2}z"#)
    }

    /// 긴 낱말이 먼저 서야 「열둘」이 「열」로 끊기지 않는다.
    @Test func longerWordsFirst() { #expect(NumberWords.any(["가", "가나다", "가나"]) == "(?:가나다|가나|가)") }
}

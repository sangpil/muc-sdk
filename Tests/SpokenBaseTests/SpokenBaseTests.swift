import Foundation
import SpokenBase
import Testing

// 말을 읽는 모듈들의 밑 — 수 낱말 표(`numbers.json`)와 꼴의 끼움.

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
        #expect(try WordPatterns.fill(#"\p{L}\P{Nd}{b}"#, from: ["b": "z"]) == #"\p{L}\P{Nd}z"#)
        #expect(try WordPatterns.fill(#"\\p{b}"#, from: ["b": "z"]) == #"\\pz"#)
    }

    /// 긴 낱말이 먼저 서야 「열둘」이 「열」로 끊기지 않는다.
    @Test func longerWordsFirst() { #expect(NumberWords.any(["가", "가나다", "가나"]) == "(?:가나다|가나|가)") }
}
